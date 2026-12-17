// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import 'widgets.dart';

/// Shows the filled form and lets the rancher share or print it.
class PdfScreen extends StatefulWidget {
  const PdfScreen({super.key, required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  final List<Uint8List> _pages = [];
  Object? _error;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _render();
  }

  Future<void> _render() async {
    try {
      await for (final page in Printing.raster(widget.bytes, dpi: 144)) {
        final png = await page.toPng();
        if (!mounted) return;
        setState(() => _pages.add(png));
      }
    } on Object catch (error) {
      _error = error;
    }
    if (mounted) setState(() => _done = true);
  }

  Future<void> _share() async {
    try {
      await Printing.sharePdf(bytes: widget.bytes, filename: widget.fileName);
    } on Object catch (error) {
      if (mounted) showMessage(context, 'Could not share: $error');
    }
  }

  Future<void> _print() async {
    try {
      await Printing.layoutPdf(
        name: widget.fileName,
        onLayout: (_) async => widget.bytes,
      );
    } on Object catch (error) {
      if (mounted) showMessage(context, 'Could not print: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Form 4130-5'),
        actions: [
          IconButton(
            tooltip: 'Print',
            icon: const Icon(Icons.print_outlined),
            onPressed: _print,
          ),
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: _share,
          ),
        ],
      ),
      body: _pages.isEmpty
          ? Center(
              child: _done
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        _error == null
                            ? 'Nothing to show.'
                            : 'The preview is not available here. Share or '
                                  'print the PDF instead.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                    )
                  : const CircularProgressIndicator(),
            )
          : InteractiveViewer(
              maxScale: 4,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 120),
                itemCount: _pages.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) => DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Image.memory(_pages[index], fit: BoxFit.contain),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _share,
        icon: const Icon(Icons.send_rounded),
        label: const Text('Share PDF'),
      ),
    );
  }
}
