/// Every player panel. A source has its own four (or three): see [kSongPanels].
enum PlayerPanel { lyrics, curiosity, credits, queue, episode, chapters, others }

/// The tabs of a song (also radio and Jam), in order.
const kSongPanels = [PlayerPanel.lyrics, PlayerPanel.curiosity, PlayerPanel.credits, PlayerPanel.queue];

/// The tabs of a podcast episode; «Capitoli» only when it has them.
List<PlayerPanel> episodePanels({required bool chapters}) => [
  PlayerPanel.episode,
  if (chapters) PlayerPanel.chapters,
  PlayerPanel.others,
  PlayerPanel.queue,
];
