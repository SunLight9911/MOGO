import 'package:flutter/material.dart';

import '../../../core/constants/mogo_copy.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../buttons/mogo_icon_button.dart';
import 'mogo_text_field.dart';

/// Search box with a clear action. It does not query a backend.
class MogoSearchField extends StatefulWidget {
  const MogoSearchField({
    super.key,
    this.controller,
    this.hint = MogoCopy.searchHint,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<MogoSearchField> createState() => _MogoSearchFieldState();
}

class _MogoSearchFieldState extends State<MogoSearchField> {
  late TextEditingController _controller;
  late bool _ownsController;

  @override
  void initState() {
    super.initState();
    _bind(widget.controller);
  }

  @override
  void didUpdateWidget(MogoSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) {
      return;
    }
    _controller.removeListener(_handleText);
    if (_ownsController) {
      _controller.dispose();
    }
    _bind(widget.controller);
  }

  void _bind(TextEditingController? controller) {
    _ownsController = controller == null;
    _controller = controller ?? TextEditingController();
    _controller.addListener(_handleText);
  }

  void _handleText() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleText);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    return MogoTextField(
      controller: _controller,
      hint: widget.hint,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      prefixIcon: Icon(
        Icons.search_rounded,
        color: MogoPalette.of(context).textMuted,
        size: 22,
      ),
      suffixIcon: _controller.text.isEmpty
          ? null
          : MogoIconButton(
              icon: Icons.close_rounded,
              label: MogoCopy.clear,
              onPressed: _clear,
              size: 44,
            ),
    );
  }
}
