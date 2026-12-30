part of 'tooltip_dialog.dart';

/// Keeps the tooltip attached to its target and within the screen.
///
/// Hides the dialog when the target is unmounted.
class _TooltipFollower extends StatefulWidget {
  final TooltipDialog dialog;
  final Widget child;

  const _TooltipFollower({
    required this.dialog,
    required this.child,
  });

  @override
  State<_TooltipFollower> createState() => _TooltipFollowerState();
}

class _TooltipFollowerState extends State<_TooltipFollower> {
  static final _noLink = LayerLink();

  final _shift = ValueNotifier(Offset.zero);
  // Cached: ancestors can't be looked up in dispose.
  late final _registry = _TooltipTargetRegistry.of(context);
  late final _overlay = context
      .findAncestorStateOfType<OverlayState>()!
      .context
      .findRenderObject()! as RenderBox;
  _EasyTooltipTargetState? _target;

  /// The one decorations are built for.
  ///
  /// Is `null` until the first frame ends: the target can be mounted, moved or
  /// replaced during it. The tooltip is only measured meanwhile.
  Alignment? _alignment;
  var _isUpdateScheduled = false;
  var _isTargetMissing = false;

  @override
  Widget build(BuildContext context) {
    if (_isTargetMissing) {
      return const SizedBox.shrink();
    }

    final dialog = widget.dialog;
    final alignment = _alignment ?? dialog.alignment;

    return _TooltipLayout(
      dialog: dialog,
      overlay: _overlay,
      margin: (MediaQuery.maybePaddingOf(context) ?? EdgeInsets.zero) +
          TooltipDialog.screenMargin,
      shift: _shift,
      onLayout: _updateAfterFrame,
      child: CompositedTransformFollower(
        link: _target?.link ?? _noLink,
        showWhenUnlinked: false,
        targetAnchor: alignment,
        followerAnchor: TooltipDialog._followerAnchorFor(alignment),
        offset: dialog._offsetFor(alignment) + _shift.value,
        child: TooltipPlacement(
          alignment: _alignment,
          shift: _shift,
          child: widget.child,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _registry.addListener(_onTargetsChanged);
  }

  @override
  void dispose() {
    _registry.removeListener(_onTargetsChanged);
    _shift.dispose();
    super.dispose();
  }

  // Targets change while the tree is built or unmounted. Hiding instantly
  // changes the animation, and AnimatedBuilder-based decorations would call
  // setState on a locked tree, so hide after the frame.
  void _onTargetsChanged() => SchedulerBinding.instance
      .addPostFrameCallback((_) => _hideWithoutTarget());

  void _hideWithoutTarget() {
    final isFollowing = mounted && _target != null;

    if (!isFollowing) {
      return;
    }

    if (!_registry.contains(widget.dialog.targetId, _target)) {
      _hide();
    }
  }

  void _hide() {
    final dialog = _TooltipScope.of(context);
    final isHiding = switch (dialog.state) {
      EasyDialogLifecycleState.hiding ||
      EasyDialogLifecycleState.hidden ||
      EasyDialogLifecycleState.disposed =>
        true,
      _ => false,
    };

    // Let the animation finish.
    if (isHiding) {
      return;
    }

    dialog.context.hideDialog(instantly: true);
  }

  void _updateAfterFrame() {
    if (_isUpdateScheduled) {
      return;
    }

    _isUpdateScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _isUpdateScheduled = false;
      _update();
    });
  }

  void _update() {
    if (!mounted) {
      return;
    }

    final target = _target ??= _registry.latest(widget.dialog.targetId);

    if (target == null) {
      _reportNoTarget();

      return;
    }

    if (!target.mounted) {
      return;
    }

    final layout = context.findRenderObject()! as _RenderTooltipLayout;
    final isPlaced = target.link.leader != null && layout.placeAt(target.box!);

    // The target is inside of another tooltip, an inactive tab, etc. Painting
    // it takes a frame anyway, so there is no need to request one.
    if (!isPlaced) {
      _updateAfterFrame();

      return;
    }

    if (layout.alignment == _alignment) {
      return;
    }

    setState(() => _alignment = layout.alignment);
  }

  void _reportNoTarget() {
    // The dialog can stay if the application controls its animation.
    setState(() => _isTargetMissing = true);
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: FlutterError(
          '$EasyTooltipTarget with id: ${widget.dialog.targetId} is not mounted',
        ),
        library: 'flutter_easy_dialogs',
      ),
    );
    _hide();
  }
}

/// Tells decorations where the tooltip is shown.
class TooltipPlacement extends InheritedWidget {
  /// It is `null` while the tooltip is measured to choose the side.
  final Alignment? alignment;

  final ValueListenable<Offset> shift;

  /// @nodoc
  const TooltipPlacement({
    required this.alignment,
    required this.shift,
    required super.child,
    super.key,
  });

  /// Decorations that animate the size must have the full one meanwhile.
  static bool isMeasuring(BuildContext context) {
    final placement = _maybeOf(context);

    return placement != null && placement.alignment == null;
  }

  static TooltipPlacement? _maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TooltipPlacement>();

  @override
  bool updateShouldNotify(TooltipPlacement oldWidget) =>
      oldWidget.alignment != alignment || oldWidget.shift != shift;
}

class _ZeroShift implements ValueListenable<Offset> {
  const _ZeroShift();

  @override
  Offset get value => Offset.zero;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

class _TooltipLayout extends SingleChildRenderObjectWidget {
  final TooltipDialog dialog;
  final RenderBox overlay;
  final EdgeInsets margin;
  final ValueNotifier<Offset> shift;
  final VoidCallback onLayout;

  const _TooltipLayout({
    required this.dialog,
    required this.overlay,
    required this.margin,
    required this.shift,
    required this.onLayout,
    required CompositedTransformFollower super.child,
  });

  @override
  _RenderTooltipLayout createRenderObject(BuildContext context) =>
      _RenderTooltipLayout(
        dialog: dialog,
        overlay: overlay,
        margin: margin,
        shift: shift,
        onLayout: onLayout,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTooltipLayout renderObject,
  ) {
    renderObject
      ..dialog = dialog
      ..margin = margin
      ..markNeedsLayout();
  }
}

/// Fills the overlay and lays out the follower so it fits the screen.
///
/// It is not painted until the target is given to [placeAt].
class _RenderTooltipLayout extends RenderProxyBox {
  TooltipDialog dialog;
  final RenderBox overlay;
  EdgeInsets margin;
  final ValueNotifier<Offset> shift;
  final VoidCallback onLayout;

  _RenderTooltipLayout({
    required this.dialog,
    required this.overlay,
    required this.margin,
    required this.shift,
    required this.onLayout,
  });

  RenderBox? _target;
  var _targetRect = Rect.zero;
  late Rect _bounds;
  Size? _screenSize;
  Alignment? _alignment;

  /// See [TooltipDialog.alignmentOf].
  Alignment? get alignment => _alignment;

  RenderFollowerLayer get _follower => child! as RenderFollowerLayer;

  /// Must be called after a frame: a part of the application can be laid out
  /// after the tooltip.
  ///
  /// Returns `false` if the [target] has no place, e.g. it is scrolled away.
  bool placeAt(RenderBox target) {
    _target = target;
    final targetRect = _findTarget();

    if (targetRect == null) {
      return false;
    }

    final isSamePlace = _alignment != null && _targetRect == targetRect;

    if (isSamePlace) {
      return true;
    }

    _targetRect = targetRect;
    _alignment ??= _chooseAlignment();
    markNeedsLayout();

    return true;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    onLayout();
    final previousScreenSize = _screenSize;
    // They are not children, so their geometry may only be read in a layout
    // callback, like LayoutBuilder does.
    invokeLayoutCallback<BoxConstraints>((_) => _readGeometry());
    final current = _alignment;

    if (current == null) {
      _layoutFollower(_bounds.size);

      return;
    }

    _layoutFollower(Size(_maxWidth(), _bounds.height));
    // Otherwise it stays the same, so the tooltip does not jump while it is
    // animated, the application is scrolled or the keyboard is opened.
    final isResized = _screenSize != previousScreenSize;
    final alignment = _alignment = isResized ? _chooseAlignment() : current;
    shift.value = _shiftFor(alignment);
    _follower
      ..leaderAnchor = alignment
      ..followerAnchor = TooltipDialog._followerAnchorFor(alignment)
      ..offset = dialog._offsetFor(alignment) + shift.value;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_alignment == null) {
      return;
    }

    super.paint(context, offset);
  }

  // The tooltip can be outside of this box, e.g. if it is inside of a padding.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      _alignment != null && _follower.hitTest(result, position: position);

  void _readGeometry() {
    final screenSize = _screenSize = overlay.size;
    _bounds = margin.deflateRect(Offset.zero & screenSize);
    _targetRect = _findTarget() ?? _targetRect;
  }

  Rect? _findTarget() {
    final target = _target;

    if (target == null) {
      return null;
    }

    final isLaidOut = target.attached && target.hasSize;

    if (!isLaidOut) {
      return null;
    }

    final rect = MatrixUtils.transformRect(
      target.getTransformTo(overlay),
      Offset.zero & target.size,
    );

    // It is not if the target is kept alive outside of the viewport.
    return rect.isFinite ? rect : null;
  }

  void _layoutFollower(Size maxSize) => _follower.layout(
        BoxConstraints.loose(
          Size(math.max(0.0, maxSize.width), math.max(0.0, maxSize.height)),
        ),
        parentUsesSize: true,
      );

  /// The width is limited by the space next to the target, so the content
  /// wraps instead of overlapping the target.
  double _maxWidth() => switch (dialog.alignment) {
        Alignment(x: < 0.0, y: 0.0) =>
          _targetRect.left - _bounds.left - dialog.offset.dx.abs(),
        Alignment(x: > 0.0, y: 0.0) =>
          _bounds.right - _targetRect.right - dialog.offset.dx.abs(),
        _ => _bounds.width,
      };

  /// The opposite one is used only if the tooltip fits there and does not fit
  /// here, like in [Tooltip].
  Alignment _chooseAlignment() {
    final requested = dialog.alignment;
    final opposite = Alignment(requested.x, -requested.y);
    final fitsOnlyOpposite = !_fits(requested) && _fits(opposite);

    return fitsOnlyOpposite ? opposite : requested;
  }

  bool _fits(Alignment alignment) {
    final rect = _rectFor(alignment);

    return rect.top >= _bounds.top && rect.bottom <= _bounds.bottom;
  }

  /// Only along the target's side, so the target is not covered.
  Offset _shiftFor(Alignment alignment) {
    final rect = _rectFor(alignment);
    final isBeside = alignment.y == 0.0 && alignment.x != 0.0;

    return Offset(
      isBeside
          ? 0.0
          : _fit(rect.left, rect.width, _bounds.left, _bounds.right) -
              rect.left,
      alignment.y == 0.0
          ? _fit(rect.top, rect.height, _bounds.top, _bounds.bottom) - rect.top
          : 0.0,
    );
  }

  /// Where the tooltip is before it is shifted.
  Rect _rectFor(Alignment alignment) {
    final size = _follower.size;
    final topLeft = alignment.withinRect(_targetRect) -
        TooltipDialog._followerAnchorFor(alignment).alongSize(size) +
        dialog._offsetFor(alignment);

    return topLeft & size;
  }

  static double _fit(double start, double extent, double min, double max) =>
      math.max(min, math.min(start, max - extent));
}
