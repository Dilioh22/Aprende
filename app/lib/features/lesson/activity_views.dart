import 'package:flutter/material.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/build_word_view.dart';
import 'package:silabilandia/features/lesson/image_to_word_view.dart';
import 'package:silabilandia/features/lesson/learn_view.dart';
import 'package:silabilandia/features/lesson/look_view.dart';
import 'package:silabilandia/features/lesson/memory_view.dart';
import 'package:silabilandia/features/lesson/order_sentence_view.dart';
import 'package:silabilandia/features/lesson/repeat_view.dart';
import 'package:silabilandia/features/lesson/syllable_listen_view.dart';
import 'package:silabilandia/features/lesson/trace_view.dart';

export 'package:silabilandia/features/lesson/activity_context.dart';
export 'package:silabilandia/features/lesson/build_word_view.dart';
export 'package:silabilandia/features/lesson/image_to_word_view.dart';
export 'package:silabilandia/features/lesson/learn_view.dart';
export 'package:silabilandia/features/lesson/look_view.dart';
export 'package:silabilandia/features/lesson/memory_view.dart';
export 'package:silabilandia/features/lesson/order_sentence_view.dart';
export 'package:silabilandia/features/lesson/repeat_view.dart';
export 'package:silabilandia/features/lesson/solvable.dart';
export 'package:silabilandia/features/lesson/syllable_listen_view.dart';
export 'package:silabilandia/features/lesson/trace_view.dart';
export 'package:silabilandia/features/lesson/word_image.dart';

/// Elige la vista según el tipo de actividad (`switch` exhaustivo).
Widget buildActivityView(
  Activity activity,
  ActivityContext ctx,
) => switch (activity) {
  LookActivity() => LookView(ctx: ctx),
  LearnActivity() => LearnView(ctx: ctx),
  SyllableListenActivity() => SyllableListenView(activity: activity, ctx: ctx),
  RepeatActivity() => RepeatView(activity: activity, ctx: ctx),
  ImageToWordActivity() => ImageToWordView(activity: activity, ctx: ctx),
  MemoryActivity() => MemoryView(activity: activity, ctx: ctx),
  BuildWordActivity() => BuildWordView(activity: activity, ctx: ctx),
  OrderSentenceActivity() => OrderSentenceView(activity: activity, ctx: ctx),
  TraceActivity() => TraceView(activity: activity, ctx: ctx),
};
