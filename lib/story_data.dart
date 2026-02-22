class StoryChapter {
  const StoryChapter({
    required this.id,
    required this.title,
    required this.description,
    required this.fen,
    this.goal = 'Checkmate',
    this.maxPlayerMoves = 1,
    this.playerColor = 'white',
  });

  final String id;
  final String title;
  final String description;
  final String fen;
  final String goal;
  final int maxPlayerMoves;
  final String playerColor;
}

const storyChapters = [
  StoryChapter(
    id: 'chapter_1',
    title: 'Chapter 1: The Opening Gate',
    description: 'Deliver checkmate in 1 move.',
    fen: '7k/6Q1/6K1/8/8/8/8/8 w - - 0 1',
    goal: 'Checkmate in 1',
    maxPlayerMoves: 1,
  ),
  StoryChapter(
    id: 'chapter_2',
    title: 'Chapter 2: Castle of Silence',
    description: 'Find the mating blow.',
    fen: '6k1/5Q2/6K1/8/8/8/8/8 w - - 0 1',
    goal: 'Checkmate in 1',
    maxPlayerMoves: 1,
  ),
  StoryChapter(
    id: 'chapter_3',
    title: 'Chapter 3: The Forked Road',
    description: 'Win with precise mate.',
    fen: '7k/5K2/6Q1/8/8/8/8/8 w - - 0 1',
    goal: 'Checkmate in 1',
    maxPlayerMoves: 1,
  ),
];
