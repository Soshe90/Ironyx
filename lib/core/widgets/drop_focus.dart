import 'package:flutter/widgets.dart';

/// Takes focus off whatever field has it. Call before opening a menu, a
/// dialog or a sheet over a page with text fields.
///
/// A modal route gives focus back to whatever held it when it closes, and a
/// field that gets focus opens the keyboard, even one closed with Back just
/// before. Marking a set as a warm-up brought the keyboard up over the
/// workout, and what was typed next went into that set's weight (seen on a
/// phone, 2026-12-17).
void dropFocus() => FocusManager.instance.primaryFocus?.unfocus();
