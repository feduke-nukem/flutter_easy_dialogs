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

  void _takeFocus() {
    if (!mounted) {
      return;
    }

    // A loader has nothing to focus, so it does not close the keyboard. It
    // could be replaced with a form later.
    if (_node.traversalDescendants.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _takeFocus());

      return;
    }

    final willTakeFocus = widget.dialog.state != .hiding && _isFocusCovered;

    if (!willTakeFocus) {
      return;
    }

    _node.requestFocus();
  }

  /// The dialog does not cover the later dialogs and the menus. The one of a
  /// scope does not cover the widgets outside of the scope and the pages above.
  bool get _isFocusCovered {
    final focused = FocusManager.instance.primaryFocus;
    final isFree = focused == null || _node.ancestors.contains(focused);

    if (isFree) {
      return true;
    }

    final target = focused.context?.findRenderObject();
    final overlay = Overlay.of(context).context.findRenderObject()!;

    return target != null && target.isIn(overlay) && !context.isBelow(target);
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
    final self = findRenderObject()!;
    var isBelow = false;

    visitAncestorElements((element) {
      final isShared =
          element.widget is Overlay &&
          self.isIn(element.renderObject!) &&
          other.isIn(element.renderObject!);

      if (!isShared) {
        return true;
      }

      final layers = <RenderObject>[];
      element.renderObject!.visitChildren(layers.add);
      isBelow = layers.indexWhere(other.isIn) > layers.indexWhere(self.isIn);

      return false;
    });

    return isBelow;
  }
}

extension on RenderObject {
  /// Whether it is the [ancestor] itself or is somewhere inside of it.
  bool isIn(RenderObject ancestor) {
    RenderObject? current = this;

    while (current != null && current != ancestor) {
      current = current.parent;
    }

    return current != null;
  }
}
