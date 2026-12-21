/// Offline horse-stance guidance shown in the Guide tab.
///
/// The ladder synthesizes traditional master guidance and modern beginner
/// classes. It is deliberately informational: schools differ and time alone
/// does not measure form. Full source links live in docs/mabu-stance-guide.md.
class GuideStep {
  const GuideStep({required this.title, required this.body});

  final String title;
  final String body;
}

class GuideFaqItem {
  const GuideFaqItem({required this.question, required this.answer});

  final String question;
  final String answer;
}

class StanceLevel {
  const StanceLevel({
    required this.number,
    required this.name,
    required this.target,
    required this.targetSeconds,
    required this.sessionSets,
    required this.restSeconds,
    required this.horizon,
    required this.focus,
    required this.basis,
  });

  final int number;
  final String name;
  final String target;

  /// Guided timer goal in seconds. Level 1 uses 30 seconds per set.
  final int targetSeconds;

  /// How many sets a guided session runs. Levels 2-5 are one clean hold.
  final int sessionSets;

  /// Rest between sets in a guided session, zero for single-hold levels.
  final int restSeconds;
  final String horizon;
  final String focus;
  final String basis;
}

const stanceIntro =
    'The horse stance, or mabu, is a wide, seated stance used as a foundation '
    'in many Chinese martial arts. It builds leg and hip strength, posture, '
    'balance and patience. Hold the shape you can control, not the lowest '
    'shape you can force.';

const alignmentFigureAsset = 'assets/images/guide-alignment.png';
const alignmentFigureLabel =
    'Horse stance alignment diagram. Front view and side view show wide feet, '
    'knees bent over the toes, an upright torso, fists at the waist, and hips '
    'sitting back and down. Thin red lines mark the floor and spine; green '
    'dots mark the knees. Numbers one to five match the setup steps.';
const alignmentCaption =
    'Front and side alignment. Red guides mark the floor line and upright '
    'spine; green dots show knees tracking over the toes. Tap to enlarge.';
const alignmentLegend =
    '1 Feet · 2 Knees · 3 Depth · 4 Spine and hands · 5 Breath';

const kneeFigureAsset = 'assets/images/guide-knee-check.png';
const kneeFigureLabel =
    'Knee alignment diagram. Left: knees track over the toes, marked with '
    'green lines. Right: knees collapsing inward, marked with red arrows.';
const kneeCaption =
    'OK: knees track over the toes (left, green). FAULT: knees collapsing '
    'inward (right, red). Stop and stand higher if this happens. Tap to '
    'enlarge.';

const levelsFigureAsset = 'assets/images/guide-levels.png';
const levelsFigureLabel =
    'Five level progression diagram. Five horse stance silhouettes stand on '
    'five ascending steps, numbered one to five, with a rising red path and '
    'green milestone dots.';
const levelsCaption =
    'Five steps from first short sets to deep practice. Time is only one '
    'measure; form comes first. Tap to enlarge.';
const levelsLegend =
    '1 Learn the shape · 2 First minute · 3 Steady three · '
    '4 Traditional five · 5 Deep practice';

const levelsIntro =
    'Use these levels as rough milestones, not a rank. Choose Follow this level '
    'here or from Train to guide your holds. Level 1 runs as three guided sets '
    'with rest; later levels are one clean hold. The timer measures time, not '
    'form: a clean shorter hold is better than a longer collapsing one, and '
    'your school may set a different standard.';

const stanceSetupSteps = <GuideStep>[
  GuideStep(
    title: 'Feet',
    body:
        'Stand with your feet about two shoulder widths apart, parallel or '
        'turned out slightly as your school teaches. Keep the whole foot on '
        'the floor and share your weight evenly.',
  ),
  GuideStep(
    title: 'Knees',
    body:
        'Bend your knees and sit down as if lowering onto a bench. Point each '
        'knee in the same direction as its foot and do not let it cave inward.',
  ),
  GuideStep(
    title: 'Depth',
    body:
        'Start higher than pictures suggest. Lower only while your spine '
        'stays tall and your breathing stays natural. Thighs parallel is a '
        'later goal, not day one.',
  ),
  GuideStep(
    title: 'Spine and hands',
    body:
        'Sit tall, tuck the tailbone slightly, drop the shoulders and keep the '
        'head level. Fists at the waist is common; ask your teacher if your '
        'school uses another hand position.',
  ),
  GuideStep(
    title: 'Breath',
    body:
        'Breathe slowly and naturally through the nose and let the belly '
        'move. Count breaths if it helps. If you cannot breathe normally, '
        'stand higher or end the hold.',
  ),
];

const stanceFaq = <GuideFaqItem>[
  GuideFaqItem(
    question: 'What is the horse stance?',
    answer:
        'Mabu is a wide, bent-knee stance used as a root and foundation in '
        'many Chinese martial arts. It trains the legs, hips, posture, '
        'balance and concentration, and is one of the first things a beginner '
        'learns in many southern kung fu schools.',
  ),
  GuideFaqItem(
    question: 'How wide should my feet be?',
    answer:
        'About two shoulder widths, or roughly three of your own foot lengths. '
        'Parallel toes are common; some southern schools turn the feet out '
        'slightly. Pick a width where your knees can track over your toes '
        'without your feet turning.',
  ),
  GuideFaqItem(
    question: 'How low should I go?',
    answer:
        'Only as low as you can hold with knees tracking, spine upright and '
        'natural breathing. Start high. Thighs roughly parallel is a goal for '
        'later months, not a first-day requirement. A higher clean stance '
        'beats a low collapsing one.',
  ),
  GuideFaqItem(
    question: 'Where should my hands be?',
    answer:
        'Most schools place fists at the waist, palms up or tucked at the '
        'sides. Some hold the arms forward. Use your school\'s position and '
        'keep the shoulders relaxed.',
  ),
  GuideFaqItem(
    question: 'How should I breathe?',
    answer:
        'Slowly and naturally, letting the belly move. Many teachers suggest '
        'about 4 to 5 calm breaths per minute. Do not hold your breath. If you '
        'cannot breathe naturally, rise a little or end the set.',
  ),
  GuideFaqItem(
    question: 'How long should a beginner hold?',
    answer:
        'Start with 3 sets of 20-30 seconds and rest fully between them, or '
        'begin with about 1 minute if that feels comfortable. Build gradually. '
        'A straight 3-minute hold is a solid early goal; 5 minutes is a '
        'traditional benchmark and 15 minutes is strong practice.',
  ),
  GuideFaqItem(
    question: 'How often should I practice?',
    answer:
        'Regular practice matters more than one heroic session. Daily practice '
        'is traditional; three sessions a week is a sensible start if your '
        'legs need recovery. Stop if your form breaks or your joints hurt.',
  ),
  GuideFaqItem(
    question: 'How quickly should I add time?',
    answer:
        'Add time only when the last set still felt steady. Traditional '
        'breath-counting adds 1-2 breaths after every 3 sessions; modern '
        'classes often add 5-10 seconds at a time. Change either time or '
        'depth in a week, not both.',
  ),
  GuideFaqItem(
    question: 'Why do my legs shake?',
    answer:
        'Shaking and a deep burn in the thigh muscles are common when you are '
        'new. Sharp, pinching or joint pain is different: stop and stand up '
        'slowly. Shorten the hold, raise the stance or rest longer.',
  ),
  GuideFaqItem(
    question: 'Should I hold as long as possible?',
    answer:
        'No. The goal is a clean hold, not a collapse. Stop when the knees '
        'cave in, the back rounds, the breath stops or the shape breaks. Long '
        'holds are not required for health or basic kung fu, and some styles '
        'train short repeated stances instead.',
  ),
  GuideFaqItem(
    question: 'Do I need a teacher?',
    answer:
        'A teacher is strongly recommended. Traditional sources warn that a '
        'simple stance is easy to practice incorrectly because you cannot see '
        'your own knees and spine. A mirror or phone video can help, but it '
        'does not replace correction. If you have pain or a health condition, '
        'check with a doctor or physiotherapist first.',
  ),
  GuideFaqItem(
    question: 'Is a low stance better?',
    answer:
        'Not by itself. Depth is earned over weeks. Schools also differ: some '
        'southern styles train long static stances, while Choy Li Fut trains '
        'brief repeated stances across forms. Follow your teacher\'s standard '
        'and keep the form checks.',
  ),
];

const stanceLevels = <StanceLevel>[
  StanceLevel(
    number: 1,
    name: 'Learn the shape',
    target: '3 sets of 20-30 seconds, high stance, full rest',
    targetSeconds: 30,
    sessionSets: 3,
    restSeconds: 45,
    horizon: 'First 1-2 weeks',
    focus:
        'Learn the foot width, knee tracking, upright spine and natural '
        'breathing.',
    basis: 'Modern beginner classes start with short holds and full rest.',
  ),
  StanceLevel(
    number: 2,
    name: 'First minute',
    target: 'One clean 1-minute hold, or 3 sets of 30-45 seconds',
    targetSeconds: 60,
    sessionSets: 1,
    restSeconds: 0,
    horizon: 'First weeks',
    focus:
        'Stay relaxed through the hold and keep the same shape from start to '
        'finish.',
    basis:
        'Grandmaster Wong Kiew Kit advises fresh beginners to start around a '
        'minute.',
  ),
  StanceLevel(
    number: 3,
    name: 'Steady three',
    target: 'One clean 3-minute hold',
    targetSeconds: 180,
    sessionSets: 1,
    restSeconds: 0,
    horizon: '2-6 months of regular practice',
    focus:
        'Begin lowering toward a parallel stance only if the knees and '
        'breathing stay clean.',
    basis:
        'Modern kung fu beginner progressions commonly use 3 minutes as an '
        'early-months target.',
  ),
  StanceLevel(
    number: 4,
    name: 'Traditional five',
    target: 'One clean 5-minute hold',
    targetSeconds: 300,
    sessionSets: 1,
    restSeconds: 0,
    horizon: 'Often 3-6+ months of daily practice',
    focus:
        'Count slow breaths, release the shoulders and keep the stance honest.',
    basis:
        'Grandmaster Wong Kiew Kit calls 5 minutes the minimum reasonable '
        'attainment, about 3 months of daily practice for many.',
  ),
  StanceLevel(
    number: 5,
    name: 'Deep practice',
    target: 'One clean 10-15 minute hold',
    targetSeconds: 900,
    sessionSets: 1,
    restSeconds: 0,
    horizon: '6-12+ months',
    focus:
        'Practice patience and relaxation; work with a teacher on subtler '
        'alignment.',
    basis:
        'Grandmaster Wong Kiew Kit says 15 minutes is "done well". Longer '
        'holds belong to specialist traditions.',
  ),
];

const lineageNote =
    'Schools differ. Some southern Shaolin and Hung Ga lineages train long '
    'static stances; Choy Li Fut\'s Ng Lun Ma uses brief repeated stances '
    'across a long form; YMAA describes longer standing practice for rooting. '
    'Use your teacher\'s standard and the form checks here. A higher clean '
    'stance beats a lower collapsing one.';

const longEnduranceNote =
    'Holds of 30-60 minutes appear in standing-meditation traditions such as '
    'YMAA and in accounts of older masters. Treat long endurance as a '
    'specialist practice with a teacher, not a beginner goal and not a '
    'requirement for health or basic kung fu.';

const safetyNote =
    'This guide is general information, not medical advice. Stop and stand up '
    'slowly if you feel sharp or pinching joint pain, dizziness, or cannot '
    'breathe naturally. Muscle burn and shaking can be normal. Check with a '
    'doctor or physiotherapist first if you have knee, hip, back, or other '
    'health concerns. A teacher can correct what a screen cannot see.';

const guideSources = <String>[
  'Grandmaster Wong Kiew Kit, "The Horse Stance", shaolin.org',
  'David Grantham and Dr. Yang Jwing-Ming, "Tai Chi Qigong Practice '
      'Foundation", YMAA',
  'Grandmaster Doc-Fai Wong, "Is It Important to Hold the Horse Stance for a '
      'Long Time?", Inside Kung-Fu, September 2008',
  'Yee\'s Hung Ga Kung Fu Academy, "The Horse Stance"',
  'Shifu Adrian Chan-Wyles, "Gongfu Horse Stance Training", Ch\'an Dao Martial '
      'Arts Association',
  'Head Academy, "Horse Stance for Beginners"',
  'Shaolin Worldwide, "The 5 Shaolin Stances"',
];
