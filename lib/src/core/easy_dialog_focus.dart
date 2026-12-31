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

    if (!_isFocusCovered) {
      return;
    }

    _node.requestFocus();
  }

  /// The dialog of a scope does not cover the widgets outside of the scope, the
  /// pages above it and the dialogs of the application.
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

    return isCovered;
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
  bool get skipTraversal =>
      super.skipTraversal || hasFocus || traversalDescendants.isEmpty;
}
