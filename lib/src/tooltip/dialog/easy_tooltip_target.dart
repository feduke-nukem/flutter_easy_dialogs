part of 'tooltip_dialog.dart';

/// Marks the area where a [TooltipDialog] with the same
/// [TooltipDialog.targetId] can be shown.
///
/// Must be placed below [FlutterEasyDialogs].
///
/// If several targets with the same [id] are mounted (e.g. the same screen
/// is pushed twice), the most recently mounted one is used.
class const EasyTooltipTarget({
  /// Identifier used by [TooltipDialog.targetId].
  required final Object id,

  /// Child widget.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Creates an instance of [EasyTooltipTarget].
  this;

  @override
  State<EasyTooltipTarget> createState() => _EasyTooltipTargetState();
}

class _EasyTooltipTargetState extends State<EasyTooltipTarget> {
  // Cached: ancestors can't be looked up in dispose.
  late final _registry = _TooltipTargetRegistry.of(context);

  final link = LayerLink();

  RenderBox? get box => context.findRenderObject() as RenderBox?;

  @override
  Widget build(BuildContext context) =>
      CompositedTransformTarget(link: link, child: widget.child);

  @override
  void initState() {
    super.initState();
    _registry.add(widget.id, this);
  }

  @override
  void didUpdateWidget(covariant EasyTooltipTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id == widget.id) return;

    _registry
      ..remove(oldWidget.id, this)
      ..add(widget.id, this);
  }

  @override
  void dispose() {
    _registry.remove(widget.id, this);
    super.dispose();
  }
}

/// Provides the registry of mounted [EasyTooltipTarget]s to its subtree.
///
/// It is a part of [FlutterEasyDialogs], so targets and tooltips (in its
/// overlay) share the same registry.
class const TooltipTargetsScope({
  /// Child widget.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// @nodoc
  this;

  @override
  State<TooltipTargetsScope> createState() => _TooltipTargetsScopeState();
}

class _TooltipTargetsScopeState extends State<TooltipTargetsScope> {
  late final _registry = _TooltipTargetRegistry(
    parent: _TooltipTargetRegistry.maybeOf(context),
  );

  @override
  Widget build(BuildContext context) =>
      _TooltipTargetsInherited(registry: _registry, child: widget.child);

  @override
  void dispose() {
    _registry.dispose();
    super.dispose();
  }
}

class const _TooltipTargetsInherited({
  required final _TooltipTargetRegistry registry,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_TooltipTargetsInherited oldWidget) =>
      oldWidget.registry != registry;
}

/// Notifies on every change of mounted targets.
class _TooltipTargetRegistry({
  /// The tooltips above a scope could be shown at its targets as well.
  required final _TooltipTargetRegistry? parent,
}) extends ChangeNotifier {
  final _targets = <Object, List<_EasyTooltipTargetState>>{};

  static _TooltipTargetRegistry? maybeOf(BuildContext context) => context
      .getInheritedWidgetOfExactType<_TooltipTargetsInherited>()
      ?.registry;

  static _TooltipTargetRegistry of(BuildContext context) {
    final registry = maybeOf(context);

    if (registry == null) {
      throw FlutterError(
        '$EasyTooltipTarget and $TooltipDialog must be used below '
        'FlutterEasyDialogs',
      );
    }

    return registry;
  }

  _EasyTooltipTargetState? latest(Object id) => _targets[id]?.last;

  bool contains(Object id, _EasyTooltipTargetState? target) =>
      _targets[id]?.contains(target) ?? false;

  void add(Object id, _EasyTooltipTargetState target) {
    (_targets[id] ??= []).add(target);
    notifyListeners();
    parent?.add(id, target);
  }

  void remove(Object id, _EasyTooltipTargetState target) {
    final targets = _targets[id]?..remove(target);
    if (targets?.isEmpty ?? false) _targets.remove(id);
    notifyListeners();
    parent?.remove(id, target);
  }
}
