/// Every player panel. A source has its own four (or three): see [kSongPanels].
enum PlayerPanel { lyrics, curiosity, credits, queue, episode, chapters, others, aired, mine, similar }

/// The tabs of a live radio.
const kRadioPanels = [PlayerPanel.aired, PlayerPanel.mine, PlayerPanel.similar, PlayerPanel.queue];

/// The tabs of a song (also Jam), in order.
const kSongPanels = [PlayerPanel.lyrics, PlayerPanel.curiosity, PlayerPanel.credits, PlayerPanel.queue];

/// The tabs of a podcast episode; «Capitoli» only when it has them.
List<PlayerPanel> episodePanels({required bool chapters}) => [
  PlayerPanel.episode,
  if (chapters) PlayerPanel.chapters,
  PlayerPanel.others,
  PlayerPanel.queue,
];
