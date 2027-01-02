// AA FILE tools/gen.py BANAVE CHE.
part of 'rating.dart';

class StarBounce extends StatefulWidget {
  const StarBounce({
    super.key,
    this.initial = 0,
    this.onChanged,
    this.width = 240,
  });

  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<StarBounce> createState() => _StarBounceState();
}

class _StarBounceState extends State<StarBounce> {
  late final _RateSim _sim = _RateSim('bounce', widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return SizedBox(
      width: widget.width,
      height: widget.width * 150 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim,
            size: const Size(240, 150),
            drag: false,
            label: 'Star rating'),
      ),
    );
  }
}

class ScorePill extends StatefulWidget {
  const ScorePill({
    super.key,
    this.initial = -1,
    this.onChanged,
    this.width = 240,
  });

  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<ScorePill> createState() => _ScorePillState();
}

class _ScorePillState extends State<ScorePill> {
  late final _RateSim _sim = _RateSim('scorepill', widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return SizedBox(
      width: widget.width,
      height: widget.width * 150 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim,
            size: const Size(240, 150),
            drag: false,
            label: 'Score 0 to 10'),
      ),
    );
  }
}

class MoodGauge extends StatefulWidget {
  const MoodGauge({
    super.key,
    this.initial = 10,
    this.onChanged,
    this.width = 240,
  });

  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<MoodGauge> createState() => _MoodGaugeState();
}

class _MoodGaugeState extends State<MoodGauge> {
  late final _RateSim _sim = _RateSim('gauge', widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return SizedBox(
      width: widget.width,
      height: widget.width * 150 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim,
            size: const Size(240, 150),
            drag: true,
            label: 'Mood gauge'),
      ),
    );
  }
}

class ScoreFly extends StatefulWidget {
  const ScoreFly({
    super.key,
    this.initial = 0,
    this.onChanged,
    this.product = 'Ceramic Mug',
    this.average = 4.2,
    this.count = 128,
    this.width = 240,
  });

  final int initial;
  final ValueChanged<int>? onChanged;
  final String product;
  final double average;
  final int count;
  final double width;

  @override
  State<ScoreFly> createState() => _ScoreFlyState();
}

class _ScoreFlyState extends State<ScoreFly> {
  late final _RateSim _sim = _RateSim('fly', widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    _sim.a.t1 = widget.product;
    _sim.a.old = (widget.average * 10).round();
    _sim.a.hit = widget.count;
    return SizedBox(
      width: widget.width,
      height: widget.width * 150 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim,
            size: const Size(240, 150),
            drag: false,
            label: 'Rate product'),
      ),
    );
  }
}

class RatingTags extends StatefulWidget {
  const RatingTags({
    super.key,
    this.initial = 0,
    this.onChanged,
    this.question = 'What went well?',
    this.tags = const ['Fast', 'Friendly', 'Clean', 'Tasty'],
    this.onTags,
    this.width = 240,
  });

  final int initial;
  final ValueChanged<int>? onChanged;
  final String question;
  final List<String> tags;
  final ValueChanged<List<String>>? onTags;
  final double width;

  @override
  State<RatingTags> createState() => _RatingTagsState();
}

class _RatingTagsState extends State<RatingTags> {
  late final _RateSim _sim = _RateSim('tags', widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    _sim.a.t1 = widget.question;
    _sim.a.tags = widget.tags.take(8).toList();
    _sim.onTags = widget.onTags;
    return SizedBox(
      width: widget.width,
      height: widget.width * 150 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim,
            size: const Size(240, 150),
            drag: false,
            label: 'Rating with tags'),
      ),
    );
  }
}

class ScoreWheel extends StatefulWidget {
  const ScoreWheel({
    super.key,
    this.initial = 9,
    this.onChanged,
    this.width = 240,
  });

  final int initial;
  final ValueChanged<int>? onChanged;
  final double width;

  @override
  State<ScoreWheel> createState() => _ScoreWheelState();
}

class _ScoreWheelState extends State<ScoreWheel> {
  late final _RateSim _sim = _RateSim('scorewheel', widget.initial);

  @override
  Widget build(BuildContext context) {
    _sim.onValue = widget.onChanged;
    return SizedBox(
      width: widget.width,
      height: widget.width * 150 / 240,
      child: FittedBox(
        child: MicroCanvas(
            sim: _sim,
            size: const Size(240, 150),
            drag: true,
            label: 'Score wheel'),
      ),
    );
  }
}
