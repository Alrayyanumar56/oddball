import '../models/game_info.dart';

/// Every game in the app. Keys match the API's /api/v1/catalog.
class GameCatalog {
  static const guessNumber = 'guess-number';
  static const guessIt = 'guess-it';
  static const oddOneOut = 'odd-one-out';
  static const reverseAudio = 'reverse-audio';
  static const stopTimer = 'stop-timer';
  static const wordChain = 'word-chain';
  static const poisonPass = 'poison-pass';
  static const mathRush = 'math-rush';
  static const numberDuel = 'number-duel';
  static const dontEatPoison = 'dont-eat-poison';
  static const mathDuel = 'math-duel';
  static const wordChainDuel = 'word-chain-duel';

  /// Games the random night never picks. They stay in All games for anyone who wants them.
  static const Set<String> notInRotation = {wordChain, wordChainDuel, mathRush, mathDuel};

  static const List<GameInfo> all = [
    GameInfo(
      key: guessNumber,
      name: 'Guess the Number',
      tagline: 'Money, salary, age, weight. Read the answers, guess the number.',
      minPlayers: 3,
      maxPlayers: 12,
      energy: Energy.talk,
      isDuo: false,
      rules: [
        'Someone gets a secret number. Everyone asks them questions.',
        'Answer honestly, but never say the number.',
        'Closest guess wins the most points.',
      ],
    ),
    GameInfo(
      key: guessIt,
      name: 'Guess It',
      tagline: 'One person knows the secret. Twenty yes-or-no questions to find it.',
      minPlayers: 3,
      maxPlayers: 12,
      energy: Energy.talk,
      isDuo: false,
      rules: [
        'The holder sees a secret: a food, a job, a celebrity...',
        'Take turns asking yes-or-no questions, or make one guess.',
        'A wrong guess skips your next turn.',
      ],
    ),
    GameInfo(
      key: oddOneOut,
      name: 'Odd One Out',
      tagline: 'Everyone has the same word. Almost everyone.',
      minPlayers: 4,
      maxPlayers: 12,
      energy: Energy.bluff,
      isDuo: false,
      rules: [
        'Everyone gets a word. One player gets a slightly different one.',
        'Say one word that fits yours, then vote someone out.',
        'Find the odd one before they blend in to the end.',
      ],
    ),
    GameInfo(
      key: reverseAudio,
      name: 'Reverse Audio Battle',
      tagline: 'Say it backwards, copy it, reverse it again. What was it?',
      minPlayers: 2,
      maxPlayers: 12,
      energy: Energy.audio,
      isDuo: false,
      rules: [
        'The speaker records a secret phrase. The phone plays it backwards.',
        'The copycat imitates the backwards sound. The phone reverses that.',
        'Everyone guesses the original phrase from the mess.',
      ],
    ),
    GameInfo(
      key: stopTimer,
      name: 'Stop the Timer',
      tagline: 'The clock disappears. Stop it on the exact second.',
      minPlayers: 2,
      maxPlayers: 12,
      energy: Energy.reflex,
      isDuo: false,
      rules: [
        'Everyone gets the same target time.',
        'The clock hides after a moment. Count in your head.',
        'Closest stop wins.',
      ],
    ),
    GameInfo(
      key: wordChain,
      name: 'Word Chain',
      tagline: 'Start with the last letter. The timer keeps shrinking.',
      minPlayers: 3,
      maxPlayers: 12,
      energy: Energy.reflex,
      isDuo: false,
      rules: [
        'Say a word that starts with the letter shown.',
        'Tap its last letter and pass the phone. Do not repeat words.',
        'Run out of time and you lose a heart.',
      ],
    ),
    GameInfo(
      key: poisonPass,
      name: 'Poison Pass',
      tagline: 'Hide the poison for the next player. Avoid the one hidden for you.',
      minPlayers: 3,
      maxPlayers: 8,
      energy: Energy.bluff,
      isDuo: false,
      rules: [
        'Hide two poison cards among six for the next player.',
        'Pick cards one at a time. Stop whenever you like.',
        'Eat the poison and you lose a life.',
      ],
    ),
    GameInfo(
      key: mathRush,
      name: 'Math Rush',
      tagline: 'Thirty seconds of quick maths each. Highest score wins.',
      minPlayers: 3,
      maxPlayers: 12,
      energy: Energy.reflex,
      isDuo: false,
      rules: [
        'Answer as many sums as you can in 30 seconds.',
        'A wrong answer costs a second.',
        'Pass the phone. Highest score wins.',
      ],
    ),
    GameInfo(
      key: numberDuel,
      name: 'Number Duel',
      tagline: 'Two secret numbers. Higher or lower until someone cracks it.',
      minPlayers: 2,
      maxPlayers: 2,
      energy: Energy.talk,
      isDuo: true,
      rules: [
        'Each of you picks a secret number from 1 to 100.',
        "Take turns guessing the other's number.",
        'First to hit it wins.',
      ],
    ),
    GameInfo(
      key: dontEatPoison,
      name: "Don't Eat the Poison",
      tagline: 'Six cards. Two are poison. Who flinches first?',
      minPlayers: 2,
      maxPlayers: 2,
      energy: Energy.bluff,
      isDuo: true,
      rules: [
        'Hide two poison cards among six while your friend looks away.',
        'They pick cards one at a time and can stop whenever they like.',
        'Three lives each. Swap every turn.',
      ],
    ),
    GameInfo(
      key: mathDuel,
      name: 'Math Duel',
      tagline: 'Face to face. Same sum. Fastest finger wins.',
      minPlayers: 2,
      maxPlayers: 2,
      energy: Energy.reflex,
      isDuo: true,
      rules: [
        'Put the phone flat between you. Each of you gets half the screen.',
        'Tap the right answer first to score.',
        'A wrong tap freezes you for a second. First to 10 wins.',
      ],
    ),
    GameInfo(
      key: wordChainDuel,
      name: 'Word Chain Duel',
      tagline: 'Just the two of you and a shrinking clock.',
      minPlayers: 2,
      maxPlayers: 2,
      energy: Energy.reflex,
      isDuo: true,
      rules: [
        'Say a word that starts with the letter shown.',
        'Tap its last letter and hand the phone over.',
        'Three lives each. Run out of time and you lose one.',
      ],
    ),
  ];

  static GameInfo byKey(String key) => all.firstWhere((g) => g.key == key);

  /// Games that suit this many players. Two players get the duo games first.
  static List<GameInfo> forPlayers(int count) =>
      all.where((g) => count >= g.minPlayers && count <= g.maxPlayers).toList();
}
