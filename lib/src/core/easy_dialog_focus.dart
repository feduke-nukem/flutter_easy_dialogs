part of 'easy_dialogs_controller.dart';

/// Lets the content of the [dialog] take the focus.
///
/// If the [dialog] has a background, it takes the focus from the widgets below
/// and keeps it, the same way as [showDialog].
class const _DialogFocus({
  required final EasyDialog dialog,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_DialogFocus> createState() => _DialogFocusState();
}

class _DialogFocusState extends State<_DialogFocus> {
  late final _DialogFocusNode _node;

  @override
  Widget build(BuildContext context) {
    final tapOutside = widget.dialog.context
        .getDecorationOfExactType<_TapOutside>();

    return Actions(
      actions: {
        // The Escape key sends it.
        if (tapOutside != null)
          DismissIntent: CallbackAction<DismissIntent>(
            onInvoke: (_) => tapOutside.handleDismiss(widget.dialog),
          ),
      },
      child: FocusScope.withExternalFocusNode(
        focusScopeNode: _node,
        child: widget.child,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    final background = widget.dialog.context
        .getDecorationOfExactType<_Background>();
    _node = _DialogFocusNode(isModal: background != null);

    if (background == null) {
      return;
    }

    // The content is not built yet.
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeFocus());
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  /// It waits for something to focus, e.g. for a form instead of a loader, so a
  /// loader does not close the keyboard, and for the dialogs above.
  void _takeFocus() {
    if (!mounted) {
      return;
    }

    final canTakeFocus =
        widget.dialog.state != .hiding &&
        _node.traversalDescendants.isNotEmpty &&
        _isFocusCovered;

    if (canTakeFocus) {
      _node.requestFocus();

      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _takeFocus());
  }

  /// The dialog does not cover the later dialogs and the menus. The one of a
  /// scope does not cover the widgets outside of the scope and the pages above.
  bool get _isFocusCovered {
    final focused = FocusManager.instance.primaryFocus;
    final isFree = focused == null || _node.ancestors.contains(focused);

    if (isFree) {
      return true;
    }

    final overlay = Overlay.of(context).context;
    var isCovered = false;

    focused.context?.visitAncestorElements((element) {
      isCovered = element == overlay;

      return !isCovered;
    });

    return isCovered && !context.isBelow(focused.context!.findRenderObject()!);
  }
}

class _DialogFocusNode({required bool isModal}) extends FocusScopeNode {
  this
    : super(
        debugLabel: 'EasyDialog',
        traversalEdgeBehavior: isModal ? .closedLoop : .parentScope,
        directionalTraversalEdgeBehavior: isModal ? .stop : .parentScope,
      );

  /// The keys enter the dialog through this node. They do not stop on a dialog
  /// that has nothing to focus and do not return to the one that they leave.
  @override
  bool get skipTraversal {
    final isLeaving = hasFocus && focusedChild != null;

    return super.skipTraversal || isLeaving || traversalDescendants.isEmpty;
  }
}

extension on BuildContext {
  /// Whether the [other] is in a later layer of an [Overlay] that has this
  /// widget, e.g. in a menu or in a dialog above it.
  bool isBelow(RenderObject other) {
    var lower = findRenderObject()!;
    var upper = other;

    // Up to the children of their closest common parent.
    while (lower != upper && lower.parent != upper.parent) {
      if (lower.parent!.depth > upper.parent!.depth) {
        lower = lower.parent!;
      } else {
        upper = upper.parent!;
      }
    }

    // The page could have its own layers, e.g. in a [Stack].
    final areLayers = lower != upper && _isOverlay(upper.parent);

    if (!areLayers) {
      return false;
    }

    final layers = <RenderObject>[];
    upper.parent!.visitChildren(layers.add);

    return layers.indexOf(upper) > layers.indexOf(lower);
  }

  /// Whether the [renderObject] is of an [Overlay] that has this widget.
  bool _isOverlay(RenderObject? renderObject) {
    var isOverlay = false;

    visitAncestorElements((element) {
      isOverlay =
          element.widget is Overlay && element.renderObject == renderObject;

      return !isOverlay;
    });

    return isOverlay;
  }
}
