#!/usr/bin/env bash
# Guardia PreToolUse: nega ciò che è distruttivo o fuori dal progetto. Exit 2 + messaggio su stderr = negato.
# Un errore dello script non nega nulla (exit 0).
set -uo pipefail

input=$(cat)
tool=$(jq -r '.tool_name // empty' <<<"$input" 2>/dev/null) || exit 0
proj=${CLAUDE_PROJECT_DIR:-$PWD}
proj=$(cd "$proj" 2>/dev/null && pwd -P) || exit 0

deny() {
  echo "Guardia: $1" >&2
  exit 2
}

# percorso consentito per le scritture: dentro il progetto o nello scratchpad /tmp/claude-*
inside() {
  local p=$1
  case $p in /*) ;; *) p=$PWD/$p ;; esac
  p=$(realpath -m -- "$p" 2>/dev/null) || return 1
  case $p in
  "$proj" | "$proj"/*) return 0 ;;
  /tmp/claude-*) return 0 ;;
  "$HOME/.claude/pilot" | "$HOME/.claude/pilot"/*) return 0 ;; # stato di /pilot: obiettivo, piani, report del breaker
  "$HOME/.claude/projects"/*/memory/*) return 0 ;; # memoria di Claude Code
  esac
  return 1
}

# Una riga per segmento di shell, senza apici né heredoc, con l'eventuale contenuto di bash -c/eval a parte.
# Se il testo non si analizza (apici non chiusi) non stampa nulla: niente negato (fail open, come il resto).
segments() {
  python3 -I -c '
import re, shlex, sys, os
WRAP = {"env", "command", "time", "nohup", "exec", "nice", "builtin", "!", "{", "}", "then", "do", "else", "elif", "if", "while",
        "timeout", "xargs", "setsid", "stdbuf", "ionice", "chrt", "flock", "watch.sh"}
# options that take a separate value, per wrapper (the first non-option argument of timeout/flock/chrt is also a value)
OPTV = {"nice": {"-n", "--adjustment"}, "timeout": {"-s", "--signal", "-k", "--kill-after"}, "env": {"-u", "--unset", "-C", "-S"},
        "xargs": {"-n", "-I", "-L", "-P", "-s", "-d", "-E", "-a"}, "stdbuf": set(), "ionice": {"-c", "-n", "-p"}, "chrt": set(),
        "flock": {"-w", "-E"}, "setsid": set(), "watch.sh": {"--heavy"}}
POSV = {"timeout": 1, "flock": 1, "chrt": 1}
SH = {"sh", "bash", "zsh", "dash"}
SEP = re.compile(r"[;&|()\n]")
def segs(text, depth=0):
    text = re.sub(r"<<-?[ \t]*([\"\x27]?)(\w+)\1[^\n]*\n.*?\n[ \t]*\2(?=\n|$)", "", text, flags=re.S)
    text = re.sub(r"`([^`]*)`", r" __SUBST__ ( \1 ) ", text).replace("$(", " __SUBST__ ( ")
    lex = shlex.shlex(text, posix=True, punctuation_chars=";&|()<>\n")
    lex.whitespace = " \t\r"
    lex.whitespace_split = True
    out, cur, prev = [], [], ""
    def flush(sep):
        nonlocal cur, prev
        while cur and (re.match(r"\w+=", cur[0]) or os.path.basename(cur[0]) in WRAP):
            w = os.path.basename(cur[0]); cur = cur[1:]
            if w == "watch.sh":  # ~/.claude/scripts/watch.sh [--heavy N] LOG -- cmd: the command follows --
                if "--" in cur: cur = cur[cur.index("--") + 1:]
                continue
            pos = POSV.get(w, 0)
            while cur and cur[0].startswith("-") and cur[0] != "-":
                o = cur[0]; cur = cur[1:]
                if o in OPTV.get(w, ()) and cur: cur = cur[1:]
            if pos and cur: cur = cur[1:]
        if cur:
            cmd = os.path.basename(cur[0])
            cur = [cmd] + cur[1:]
            if cmd in SH and prev in ("curl", "wget"):
                out.append("curlsh")
            out.append(" ".join(cur).replace("\n", " "))
            if depth < 3:
                for t in cur[1:]:
                    if "__SUBST__" in t or "$(" in t or "`" in t:
                        out.extend(segs(t, depth + 1))
                if cmd in SH:
                    for i, t in enumerate(cur[1:-1], 1):
                        if re.fullmatch(r"-[a-z]*c[a-z]*", t):
                            out.extend(segs(cur[i + 1], depth + 1))
                elif cmd == "eval":
                    out.extend(segs(" ".join(cur[1:]), depth + 1))
        prev = os.path.basename(cur[0]) if cur and sep == "|" else ""
        cur = []
    for tok in lex:
        if tok and SEP.search(tok) and not re.search(r"[^;&|()<>\n]", tok):
            if re.fullmatch(r"[<>]+", tok):
                cur.append(tok)
            else:
                flush(tok[-1] if tok.startswith("|") and tok != "||" else "")
        else:
            cur.append(tok)
    flush("")
    return out
try:
    print("\n".join(segs(sys.stdin.read())))
except Exception:
    pass
' <<<"$1"
}

case $tool in
Edit | Write | MultiEdit | NotebookEdit)
  f=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input")
  [ -n "$f" ] || exit 0
  inside "$f" || deny "scrittura fuori dal progetto negata ($f). Lavora solo dentro $proj."
  case $(basename "$f") in .env | key.properties | *.jks | *.keystore) deny "file di segreti: non toccarlo." ;; esac
  ;;
Bash)
  c=$(jq -r '.tool_input.command // empty' <<<"$input")
  [ -n "$c" ] || exit 0
  # Le regole guardano la parola di comando di ogni segmento della riga (; && || | a capo, anche dentro
  # $(...), bash -c '...', eval): testo tra apici e heredoc non è mai un comando. Limiti: il testo di un
  # heredoc dato a una shell non è controllato; un $(...) dentro apici doppi è testo.
  while IFS= read -r seg; do
    [ -n "$seg" ] || continue
    cmd=${seg%% *}
    case $cmd in
    sudo) deny "sudo: mettilo in «Tocca a te» per l'utente." ;;
    curlsh) deny "esecuzione di script scaricati negata." ;;
    mkfs* | shutdown | reboot) deny "comando di sistema negato." ;;
    dd) grep -Eq '[[:space:]]if=' <<<"$seg" && deny "comando di sistema negato." ;;
    git)
      # sottocomando = primo token che non è un'opzione (-C e -c prendono un valore)
      sub="" rest="" skip=0
      for tok in ${seg#git}; do
        if [ -n "$sub" ]; then rest="$rest $tok"; continue; fi
        if [ $skip = 1 ]; then skip=0; continue; fi
        case $tok in -C | -c) skip=1 ;; -*) ;; *) sub=$tok ;; esac
      done
      case $sub in
      push) grep -Eq '(--force|--force-with-lease|--force-if-includes|[[:space:]]-[a-zA-Z]*f([[:space:]]|$)|--delete|[[:space:]]-d([[:space:]]|$)|--mirror|--prune|[[:space:]]\+[^[:space:]]+|[[:space:]]:[^[:space:]]+)' <<<"$rest" && deny "git push forzato, che cancella o in mirror: negato." ;;
      reset) case $rest in *' --hard'*) deny "comando git distruttivo: usa un'alternativa non distruttiva." ;; esac ;;
      clean) deny "comando git distruttivo: usa un'alternativa non distruttiva." ;;
      checkout) grep -Eq '^([[:space:]]+--)?[[:space:]]+\.$' <<<"$rest" && deny "comando git distruttivo: usa un'alternativa non distruttiva." ;;
      stash) deny "git stash nell'albero condiviso porta via il lavoro degli altri agenti: committa i tuoi file con git commit -- <file>, o usa un worktree." ;;
      esac
      ;;
    dart)
      # dart format solo su file .dart elencati (D-434): una cartella riformatterebbe centinaia di file non tuoi
      case $seg in 'dart format'*)
        args=${seg#dart format}
        case $args in *__SUBST__*) args="" ;; *) [ -n "$args" ] || deny "dart format senza file .dart elencati: indica i file che hai toccato (D-434)." ;; esac # file da una sostituzione (git diff --name-only): non verificabili qui
        for tok in $args; do
          case $tok in -* | *.dart | [0-9]*) ;; *) deny "dart format solo su file .dart elencati, mai su cartelle ($tok, D-434)." ;; esac
        done
        [ -z "$args" ] || grep -Eq '\.dart([[:space:]]|$)' <<<"$args" || deny "dart format senza file .dart elencati: indica i file che hai toccato (D-434)."
        ;;
      esac
      ;;
    rm)
      # rm ricorsivo: ogni argomento deve stare dentro il progetto o nello scratchpad
      if grep -Eq '(^|[[:space:]])(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)([[:space:]]|$)' <<<"$seg"; then
        for tok in $seg; do
          case $tok in -* | rm) continue ;; esac
          case $tok in *'$'* | '~'* | '*') deny "rm -r con percorso non verificabile ($tok)." ;; esac
          case $tok in /* | ./* | ../* | [a-zA-Z0-9_.]*) inside "$tok" || deny "rm -r fuori dal progetto negato ($tok)." ;; esac
        done
      fi
      ;;
    esac
  done < <(segments "$c")
  ;;
esac
exit 0
