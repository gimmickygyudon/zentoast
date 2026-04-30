import 'dart:async' show Timer;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:motor/motor.dart';
import 'package:oref/oref.dart';

part 'utils.dart';

/// A category for grouping and filtering toasts.
///
/// Categories allow you to organize toasts and display them in different
/// [ToastViewer] widgets based on their type. For example, you might want
/// error toasts in one location and success toasts in another.
///
/// Example:
/// ```dart
/// Toast(
///   category: ToastCategory.error,
///   builder: (toast) => ErrorToast(...),
/// ).show(context);
/// ```
extension type const ToastCategory(String name) {
  /// General purpose toasts. This is the default category.
  static const general = ToastCategory('general');

  /// Success notification toasts.
  static const success = ToastCategory('success');

  /// Warning notification toasts.
  static const warning = ToastCategory('warning');

  /// Error notification toasts.
  static const error = ToastCategory('error');
}

/// A toast instance that can be shown or hidden.
///
/// Toasts are headless widgets - you provide the UI via the [builder] function.
/// The toast system handles animation, positioning, and lifecycle management.
///
/// Example:
/// ```dart
/// Toast(
///   height: 64,
///   category: ToastCategory.success,
///   builder: (toast) => Container(
///     padding: EdgeInsets.all(16),
///     child: Text('Hello, World!'),
///   ),
/// ).show(context);
/// ```
class Toast {
  Toast._({
    required this.id,
    required this.builder,
    this.height,
    this.category = ToastCategory.general,
  });

  /// Creates a new toast instance.
  ///
  /// [builder] is called to build the toast widget. The [Toast] instance is
  /// passed to the builder so you can call [hide] from within the widget.
  ///
  /// [height] specifies the height of the toast in logical pixels. This is used
  /// for layout calculations and animations. If null, the height will be
  /// dynamically calculated based on the child widget. Defaults to 64 when not
  /// provided, but can be set to null explicitly for dynamic height.
  ///
  /// [category] specifies the category of this toast. Used for filtering toasts
  /// in [ToastViewer]. Defaults to [ToastCategory.general].
  factory Toast({
    required Widget Function(Toast data) builder,
    double? height,
    ToastCategory category = ToastCategory.general,
  }) {
    final id = UniqueKey();
    return Toast._(
      id: '${id.hashCode}',
      builder: builder,
      height: height,
      category: category,
    );
  }

  /// Unique identifier for this toast instance.
  final String id;

  /// Height of the toast in logical pixels.
  ///
  /// Used for layout calculations and animations. If null, the height will be
  /// dynamically calculated based on the child widget. Defaults to 64.
  final double? height;

  /// Category of this toast.
  ///
  /// Used by [ToastViewer] to filter which toasts to display.
  /// Defaults to [ToastCategory.general].
  final ToastCategory category;

  /// Builder function that creates the toast widget.
  ///
  /// The [Toast] instance is passed as a parameter, allowing you to call
  /// [hide] from within the widget (e.g., in a close button).
  final Widget Function(Toast data) builder;

  /// Hides this toast with animation.
  ///
  /// The toast will be removed from the stack after the hide animation completes.
  void hide(BuildContext context) => ToastProvider.of(context).hide(this);

  /// Shows this toast in the nearest [ToastViewer].
  ///
  /// The toast will appear with an entrance animation and be added to the
  /// toast stack managed by [ToastProvider].
  void show(BuildContext context) => ToastProvider.of(context).show(this);
}

/// Theme configuration for toast viewers.
///
/// Controls the spacing and padding of toast stacks. This theme can be
/// provided via [ToastThemeProvider] or accessed through `Theme.of(context)`.
///
/// Example:
/// ```dart
/// ToastTheme(
///   viewerPadding: EdgeInsets.all(16),
///   gap: 12,
/// )
/// ```
class ToastTheme extends ThemeExtension<ToastTheme> {
  /// Creates a new toast theme.
  ///
  /// [viewerPadding] is the padding around the entire toast stack.
  /// [gap] is the spacing between individual toasts in the stack.
  const ToastTheme({required this.viewerPadding, required this.gap});

  /// efault toast theme.
  static const kDefault = ToastTheme(viewerPadding: EdgeInsets.all(12), gap: 8);

  /// Padding around the toast viewer container.
  ///
  /// This creates space between the toasts and the edges of the screen
  /// or parent widget.
  final EdgeInsets viewerPadding;

  /// Gap between individual toasts in the stack.
  ///
  /// When toasts are collapsed (not hovered), only this gap is visible
  /// between toasts. When expanded (hovered), the full toast height plus
  /// this gap is used.
  final double gap;

  /// Creates a copy of this theme with the given fields replaced.
  ///
  /// If a parameter is null, the corresponding value from this theme is used.
  @override
  ThemeExtension<ToastTheme> copyWith({
    EdgeInsets? viewerPadding,
    double? gap,
  }) {
    return ToastTheme(
      viewerPadding: viewerPadding ?? this.viewerPadding,
      gap: gap ?? this.gap,
    );
  }

  /// Linearly interpolates between two themes.
  ///
  /// Used by Flutter's theme system to animate between theme changes.
  /// [t] is the interpolation factor, typically between 0.0 and 1.0.
  @override
  ThemeExtension<ToastTheme> lerp(covariant ToastTheme? other, double t) {
    return ToastTheme(
      viewerPadding:
          EdgeInsets.lerp(viewerPadding, other?.viewerPadding, t) ??
          viewerPadding,
      gap: lerpDouble(gap, other?.gap, t) ?? gap,
    );
  }
}

/// Provides [ToastTheme] to descendant widgets via the theme system.
///
/// Wrap your app or a subtree with this widget to configure toast spacing
/// and padding. If [data] is null, default values are used.
///
/// Example:
/// ```dart
/// ToastThemeProvider(
///   data: ToastTheme(
///     viewerPadding: EdgeInsets.all(16),
///     gap: 12,
///   ),
///   child: MyApp(),
/// )
/// ```
class ToastThemeProvider extends StatelessWidget {
  /// Creates a theme provider for toasts.
  ///
  /// [data] is the theme configuration. If null, defaults to
  /// `ToastTheme(viewerPadding: EdgeInsets.all(12), gap: 8)`.
  ///
  /// [child] is the widget subtree that will have access to this theme.
  const ToastThemeProvider({super.key, this.data, required this.child});

  /// The toast theme configuration.
  ///
  /// If null, default values are used.
  final ToastTheme? data;

  /// The widget subtree that will have access to this theme.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = this.data ?? ToastTheme.kDefault;
    return Theme(
      data: theme.copyWith(
        extensions: {
          ...theme.extensions.values.where(
            (extension) => extension is! ToastTheme,
          ),
          data,
        },
      ),
      child: child,
    );
  }
}

/// Provides toast management functionality to descendant widgets.
///
/// This widget manages the toast stack and provides methods to show and hide
/// toasts. Use [create] to wrap your app root, and [of] to access the provider
/// from descendant widgets.
///
/// Example:
/// ```dart
/// void main() {
///   runApp(
///     ToastProvider.create(
///       child: MyApp(),
///     ),
///   );
/// }
/// ```
class ToastProvider extends InheritedWidget {
  const ToastProvider._({
    required this.data,
    required this.willDeleteToastIndex,
    required this.onDragToastIndex,
    required this.measuredHeights,
    required super.child,
  });

  /// Returns the nearest [ToastProvider] ancestor.
  ///
  /// Throws if no [ToastProvider] is found in the widget tree.
  ///
  /// Example:
  /// ```dart
  /// final provider = ToastProvider.of(context);
  /// provider.show(myToast);
  /// ```
  static ToastProvider of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ToastProvider>()!;

  /// Creates a [ToastProvider] widget.
  ///
  /// Wrap your app root with this to enable toast functionality throughout
  /// your app. Only one [ToastProvider] is needed per app.
  ///
  /// Example:
  /// ```dart
  /// ToastProvider.create(
  ///   child: MaterialApp(...),
  /// )
  /// ```
  static Widget create({required Widget child}) {
    return Builder(
      builder: (context) {
        return ToastProvider._(
          data: ReactiveList<Toast>.scoped(context, const []),
          willDeleteToastIndex: ReactiveSet<int>.scoped(context, const <int>{}),
          onDragToastIndex: ReactiveSet<int>.scoped(context, const <int>{}),
          measuredHeights: signal<Map<String, double>>(
            context,
            <String, double>{},
          ),
          child: child,
        );
      },
    );
  }

  /// The list of active toasts in the stack.
  ///
  /// This is a reactive list that updates when toasts are added or removed.
  @visibleForTesting
  final ReactiveList<Toast> data;

  /// Set of toast indices that are marked for deletion.
  ///
  /// Used internally to track toasts that are animating out.
  @visibleForTesting
  final ReactiveSet<int> willDeleteToastIndex;

  /// Set of toast indices that are currently being dragged.
  ///
  /// Used internally to pause auto-dismissal during drag gestures.
  @visibleForTesting
  final ReactiveSet<int> onDragToastIndex;

  /// Maps toast IDs to their measured heights.
  ///
  /// Used internally to store dynamically measured heights when the toast
  /// height parameter is null.
  @visibleForTesting
  final WritableSignal<Map<String, double>> measuredHeights;

  /// Adds a toast to the stack.
  ///
  /// The toast will appear in all [ToastViewer] widgets that are configured
  /// to display it.
  ///
  /// Example:
  /// ```dart
  /// final toast = Toast(builder: (t) => Text('Hello'));
  /// ToastProvider.of(context).show(toast);
  /// ```
  void show(Toast toast) {
    data.add(toast);
  }

  /// Removes a toast from the stack with animation.
  ///
  /// The toast will animate out and be removed after the animation completes.
  ///
  /// Example:
  /// ```dart
  /// ToastProvider.of(context).hide(toast);
  /// ```
  void hide(Toast toast) {
    final index = data.indexOf(toast);
    if (index != -1) willDeleteToastIndex.add(index);
  }

  @override
  bool updateShouldNotify(covariant ToastProvider oldWidget) => false;
}

/// A widget that displays a stack of toasts with animations and gestures.
///
/// Place this widget in your widget tree to render toasts. You can have
/// multiple [ToastViewer] widgets with different alignments to show toasts
/// in different positions.
///
/// [categories] allows filtering which toasts are displayed. If null or empty,
/// all toasts are shown. If provided, only toasts matching one of the specified
/// categories will be displayed.
///
/// Example:
/// ```dart
/// // Show all toasts
/// ToastViewer(
///   alignment: Alignment.topRight,
///   delay: Duration(seconds: 3),
///   visibleCount: 3,
/// )
///
/// // Show only error and warning toasts
/// ToastViewer(
///   alignment: Alignment.bottomLeft,
///   categories: [ToastCategory.error, ToastCategory.warning],
/// )
/// ```
class ToastViewer extends StatelessWidget {
  const ToastViewer({
    super.key,
    this.alignment = Alignment.topRight,
    this.delay = const Duration(milliseconds: 2000),
    this.visibleCount = 3,
    this.categories,
    this.width,
    this.thresholdFullWidth,
  });

  final Duration? delay;
  final Alignment alignment;
  final int visibleCount;
  final List<ToastCategory>? categories;
  final double? width;
  final double? thresholdFullWidth;

  List<int> _filterToastIndexes(List<Toast> allToasts) {
    final categories = this.categories;
    if (categories == null || categories.isEmpty) {
      return List<int>.generate(allToasts.length, (i) => i);
    }

    return [
      for (var i = 0; i < allToasts.length; i++)
        if (categories.contains(allToasts[i].category)) i,
    ];
  }

  double _getEffectiveHeight(Toast toast, ToastProvider provider) {
    return toast.height ?? provider.measuredHeights()[toast.id] ?? 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final toastProvider = ToastProvider.of(context);
    final isHovered = signal(context, false);
    final paused = signal(context, false);
    final timers = useMemoized(context, _ToastViewerTimers.new);
    onUnmounted(context, timers.dispose);

    void setHoverDebounced(bool value, {Duration? delay}) {
      timers.hoverDebounce?.cancel();
      if (untrack(paused.call)) return;
      timers.hoverDebounce = Timer(
        delay ?? const Duration(milliseconds: 200),
        () {
          if (!untrack(paused.call)) isHovered.set(value);
        },
      );
    }

    void resetCleanUpDelete() {
      timers.cleanUpDelete?.cancel();
    }

    void resetPeriodicDelete() {
      timers.periodicDelete?.cancel();
    }

    effect(context, () {
      onEffectCleanup(resetCleanUpDelete);
      onEffectDispose(resetCleanUpDelete);
      toastProvider.data.length;
      toastProvider.willDeleteToastIndex.length;

      if (toastProvider.willDeleteToastIndex.isEmpty ||
          toastProvider.willDeleteToastIndex.length !=
              toastProvider.data.length) {
        return;
      }

      timers.cleanUpDelete = Timer(
        const Duration(milliseconds: 250),
        () => batch(() {
          final removedToastIds =
              toastProvider.data.map((toast) => toast.id).toSet();
          final currentHeights = toastProvider.measuredHeights();
          toastProvider.measuredHeights.set({
            for (final entry in currentHeights.entries)
              if (!removedToastIds.contains(entry.key)) entry.key: entry.value,
          });
          toastProvider.data.clear();
          toastProvider.willDeleteToastIndex.clear();
        }),
      );
    });
    effect(context, () {
      onEffectCleanup(resetPeriodicDelete);
      onEffectDispose(resetPeriodicDelete);
      toastProvider.willDeleteToastIndex.length;
      toastProvider.data.length;
      toastProvider.onDragToastIndex.length;
      if (toastProvider.onDragToastIndex.isNotEmpty || paused()) return;
      if (delay == null) return;

      timers.periodicDelete = Timer(delay!, () {
        final allToasts = untrack(() => toastProvider.data);
        if (allToasts.isEmpty) return;

        final masterIndexes = _filterToastIndexes(allToasts);
        if (masterIndexes.isEmpty) return;

        final willDeleteToastIndex = untrack(
          () => toastProvider.willDeleteToastIndex,
        );
        for (final masterIndex in masterIndexes) {
          if (!willDeleteToastIndex.contains(masterIndex)) {
            toastProvider.hide(allToasts[masterIndex]);
            break;
          }
        }
      });
    });

    final toastTheme =
        Theme.of(context).extension<ToastTheme>() ?? ToastTheme.kDefault;
    final (isTop, isBottom, isLeft, isRight, isCenterX) = (
      alignment.y < 0,
      alignment.y > 0,
      alignment.x < 0,
      alignment.x > 0,
      alignment.x == 0,
    );
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final viewerPadding = EdgeInsets.fromLTRB(
      toastTheme.viewerPadding.left,
      toastTheme.viewerPadding.top,
      toastTheme.viewerPadding.right,
      toastTheme.viewerPadding.bottom + (isBottom ? viewInsets.bottom : 0.0),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final width =
            size.width < (thresholdFullWidth ?? 600)
                ? size.width
                : (this.width ?? 400);
        final toastWidth = width - viewerPadding.horizontal;
        final stackInnerWidth = size.width - viewerPadding.horizontal;

        return SignalBuilder(
          builder: (context) {
            final allToasts = toastProvider.data;
            toastProvider.measuredHeights();
            final masterIndexes = _filterToastIndexes(allToasts);
            final willDeleteToastIndex = toastProvider.willDeleteToastIndex;
            final hovered = isHovered() || paused();
            final gap = toastTheme.gap;

            final positions = List.filled(masterIndexes.length, (0, 0.0));
            var visualIndex = 0;
            var expandedOffset = 0.0;
            for (var i = masterIndexes.length - 1; i >= 0; i--) {
              final masterIndex = masterIndexes[i];
              positions[i] = (visualIndex, expandedOffset);
              if (!willDeleteToastIndex.contains(masterIndex)) {
                expandedOffset +=
                    _getEffectiveHeight(allToasts[masterIndex], toastProvider) +
                    gap;
                visualIndex++;
              }
            }

            return Align(
              alignment: alignment,
              child: Padding(
                padding: viewerPadding,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final (filteredIndex, masterIndex)
                        in masterIndexes.indexed)
                      SignalBuilder(
                        key: ValueKey(allToasts[masterIndex].id),
                        builder: (context) {
                          final toast = allToasts[masterIndex];
                          final effectiveToastHeight = _getEffectiveHeight(
                            toast,
                            toastProvider,
                          );
                          final (positionedIndex, expandedHeight) =
                              positions[filteredIndex];
                          final baseHeight =
                              hovered ? expandedHeight : gap * positionedIndex;
                          final baseScale =
                              hovered ? 1.0 : 1.0 - 0.03 * positionedIndex;
                          final baseOpacity =
                              positionedIndex >= visibleCount ? 0.0 : 1.0;
                          final isMarkDeleted = willDeleteToastIndex.contains(
                            masterIndex,
                          );

                          final firstAppear = signal(context, true);
                          effect(context, () {
                            if (!firstAppear()) return;
                            final timer = Timer(
                              Durations.medium2,
                              () => firstAppear.set(false),
                            );
                            onEffectDispose(timer.cancel);
                          });

                          final manualDragPosition = signal(context, 0.0);

                          void endDrag({
                            DragEndDetails? details,
                            bool reset = false,
                          }) {
                            toastProvider.onDragToastIndex.remove(masterIndex);
                            final v = details?.primaryVelocity;
                            if (v == null) {
                              if (reset) manualDragPosition.set(0.0);
                              return;
                            }

                            if ((alignment.y > 0 && v > 50) ||
                                (alignment.y < 0 && v < 50)) {
                              toastProvider.hide(toast);
                            } else {
                              manualDragPosition.set(0.0);
                            }
                          }

                          final isFirstAppear = firstAppear();
                          final transformY =
                              isFirstAppear
                                  ? -34.0
                                  : isMarkDeleted
                                  ? -(effectiveToastHeight + gap * 2) +
                                      baseHeight
                                  : baseHeight;
                          final scale = isFirstAppear ? 0.97 : baseScale;
                          final opacity =
                              (isMarkDeleted || isFirstAppear)
                                  ? 0.0
                                  : baseOpacity;
                          final dragPosition = manualDragPosition();

                          final appearOffsetMotion =
                              isFirstAppear
                                  ? const CurvedMotion(
                                    Durations.medium1,
                                    Curves.easeOutExpo,
                                  )
                                  : const Motion.snappySpring(
                                    duration: Duration(milliseconds: 500),
                                  );
                          final appearScaleMotion =
                              isFirstAppear
                                  ? (const Motion.snappySpring()).segment(
                                    length: 0.1,
                                  )
                                  : const Motion.snappySpring(
                                    duration: Duration(milliseconds: 500),
                                  );
                          final appearOpacityMotion =
                              isFirstAppear
                                  ? const Motion.linear(Durations.medium1)
                                  : const Motion.snappySpring();

                          return ((
                            Offset transform,
                            double scale,
                            double opacity,
                          ) {
                            final clampedOpacity =
                                opacity.clamp(0, 1).toDouble();

                            return Positioned(
                              top: isTop ? transform.dy : null,
                              bottom: isBottom ? transform.dy : null,
                              left:
                                  isCenterX
                                      ? (stackInnerWidth - toastWidth) / 2 +
                                          transform.dx
                                      : (isLeft ? transform.dx : null),
                              right: isRight ? transform.dx : null,
                              width: toastWidth,
                              child: IgnorePointer(
                                ignoring: clampedOpacity == 0,
                                child: RepaintBoundary(
                                  key: ValueKey(toast.id),
                                  child: Transform.scale(
                                    scale: scale,
                                    child: Opacity(
                                      opacity: clampedOpacity,
                                      child: MouseRegion(
                                        onEnter: (_) => setHoverDebounced(true),
                                        onExit: (_) => setHoverDebounced(false),
                                        child: ((
                                          double userDragPosition,
                                          double opacity,
                                        ) {
                                          return Transform.translate(
                                            offset: Offset(0, userDragPosition),
                                            child: Opacity(
                                              opacity:
                                                  opacity
                                                      .clamp(0, 1)
                                                      .toDouble(),
                                              child: GestureDetector(
                                                onTap: () {
                                                  if (!isHovered()) {
                                                    paused.set(!paused());
                                                  }
                                                },
                                                onVerticalDragStart: (_) {
                                                  manualDragPosition.set(0.0);
                                                  toastProvider.onDragToastIndex
                                                      .add(masterIndex);
                                                },
                                                onVerticalDragUpdate:
                                                    (details) =>
                                                        manualDragPosition.set(
                                                          manualDragPosition() +
                                                              details.delta.dy,
                                                        ),
                                                onVerticalDragCancel:
                                                    () => endDrag(reset: true),
                                                onVerticalDragEnd:
                                                    (details) => endDrag(
                                                      details: details,
                                                    ),
                                                child: LayoutBuilder(
                                                  builder: (
                                                    context,
                                                    constraints,
                                                  ) {
                                                    return _DynamicHeightToast(
                                                      toast: toast,
                                                      toastProvider:
                                                          toastProvider,
                                                      toastTheme: toastTheme,
                                                      alignment: alignment,
                                                      getEffectiveHeight:
                                                          (toast) =>
                                                              _getEffectiveHeight(
                                                                toast,
                                                                toastProvider,
                                                              ),
                                                      width:
                                                          constraints.maxWidth,
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                          );
                                        }).motion(
                                          MotionArgument.single(
                                            dragPosition,
                                            toastProvider.onDragToastIndex
                                                    .contains(masterIndex)
                                                ? MotionPresets.instant
                                                : const Motion.snappySpring(),
                                          ),
                                          MotionArgument.single(
                                            dragPosition * alignment.y.sign > 20
                                                ? 0.0
                                                : 1.0,
                                            const Motion.snappySpring(),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).motion(
                            MotionArgument.offset(
                              Offset(0.0, transformY),
                              appearOffsetMotion,
                            ),
                            MotionArgument.single(scale, appearScaleMotion),
                            MotionArgument.single(opacity, appearOpacityMotion),
                          );
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DynamicHeightToast extends StatefulWidget {
  const _DynamicHeightToast({
    required this.toast,
    required this.toastProvider,
    required this.toastTheme,
    required this.alignment,
    required this.getEffectiveHeight,
    required this.width,
  });

  final Toast toast;
  final ToastProvider toastProvider;
  final ToastTheme toastTheme;
  final Alignment alignment;
  final double Function(Toast toast) getEffectiveHeight;
  final double width;

  @override
  State<_DynamicHeightToast> createState() => _DynamicHeightToastState();
}

class _DynamicHeightToastState extends State<_DynamicHeightToast> {
  final GlobalKey _measureKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureChild());
  }

  @override
  void didUpdateWidget(covariant _DynamicHeightToast oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.toast.id != widget.toast.id ||
        (widget.toast.height == null &&
            !widget.toastProvider.measuredHeights().containsKey(
              widget.toast.id,
            ))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureChild());
    }
  }

  void _measureChild() {
    if (!mounted || widget.toast.height != null) return;

    Future.microtask(() {
      if (!mounted) return;

      final renderObject = _measureKey.currentContext?.findRenderObject();
      if (renderObject is! RenderBox) return;

      double measuredHeight;
      try {
        measuredHeight = renderObject.getMaxIntrinsicHeight(widget.width);
        if (measuredHeight == double.infinity || measuredHeight > 100000) {
          measuredHeight = renderObject.size.height;
        }
      } catch (_) {
        measuredHeight = renderObject.size.height;
      }

      if (measuredHeight <= 0 || measuredHeight >= 100000) return;

      final currentHeights = widget.toastProvider.measuredHeights();
      final existingHeight = currentHeights[widget.toast.id];
      if (existingHeight == null ||
          (existingHeight - measuredHeight).abs() > 0.1) {
        widget.toastProvider.measuredHeights.set({
          ...currentHeights,
          widget.toast.id: measuredHeight,
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (context) {
        final measuredHeights = widget.toastProvider.measuredHeights();
        final needsMeasurement =
            widget.toast.height == null &&
            !measuredHeights.containsKey(widget.toast.id);

        if (needsMeasurement) {
          return SizedBox(
            width: widget.width,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxHeight = MediaQuery.of(context).size.height;
                return ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: 0,
                    maxHeight: maxHeight > 0 ? maxHeight : 10000,
                  ),
                  child: Container(
                    key: _measureKey,
                    child: widget.toast.builder(widget.toast),
                  ),
                );
              },
            ),
          );
        }

        return SizedBox(
          height:
              widget.getEffectiveHeight(widget.toast) + widget.toastTheme.gap,
          child: ColoredBox(
            color: Colors.transparent,
            child: Align(
              alignment: widget.alignment,
              child: SizedBox(
                width: widget.width,
                child: widget.toast.builder(widget.toast),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ToastViewerTimers {
  Timer? cleanUpDelete;
  Timer? hoverDebounce;
  Timer? periodicDelete;

  void dispose() {
    cleanUpDelete?.cancel();
    hoverDebounce?.cancel();
    periodicDelete?.cancel();
  }
}
