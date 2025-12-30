import 'dart:async' show Timer;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:motor/motor.dart';
import 'package:oref/oref.dart';

import 'package:zentoast/src/logger.dart';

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
class ToastCategory {
  /// Creates a custom toast category.
  ///
  /// [name] is the identifier for this category.
  const ToastCategory(this.name);

  /// General purpose toasts. This is the default category.
  static const general = ToastCategory('general');

  /// Success notification toasts.
  static const success = ToastCategory('success');

  /// Warning notification toasts.
  static const warning = ToastCategory('warning');

  /// Error notification toasts.
  static const error = ToastCategory('error');

  /// The identifier for this category.
  final String name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToastCategory &&
          runtimeType == other.runtimeType &&
          name == other.name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'ToastCategory($name)';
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
    this.tags = const [],
    this.payload,
    DateTime? creationTime,
  }) : creationTime = creationTime ?? DateTime.now();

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
  ///
  /// [tags] is a list of strings to categorize or filter the toast for logging
  /// purposes.
  ///
  /// [payload] is an optional map of data to be associated with the toast.
  /// This data can be logged and searched later.
  factory Toast({
    required Widget Function(Toast data) builder,
    double? height,
    ToastCategory category = ToastCategory.general,
    List<String> tags = const [],
    Map<String, dynamic>? payload,
  }) {
    final id = UniqueKey();
    return Toast._(
      id: '${id.hashCode}',
      builder: builder,
      height: height,
      category: category,
      tags: tags,
      payload: payload,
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

  /// Tags associated with this toast.
  final List<String> tags;

  /// Optional payload data associated with this toast.
  final Map<String, dynamic>? payload;

  /// The time when this toast was created.
  final DateTime creationTime;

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
    final data =
        this.data ?? ToastTheme(viewerPadding: EdgeInsets.all(12), gap: 8);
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
    required this.indexToastMap,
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
        final data = signal<List<Toast>>(context, []);
        final indexToastMap = signal<Map<String, int>>(context, {});
        final willDeleteToastIndex = signal<Set<int>>(context, {});
        final onDragToastIndex = signal<Set<int>>(context, {});
        final measuredHeights = signal<Map<String, double>>(context, {});

        return ToastProvider._(
          data: data,
          indexToastMap: indexToastMap,
          willDeleteToastIndex: willDeleteToastIndex,
          onDragToastIndex: onDragToastIndex,
          measuredHeights: measuredHeights,
          child: child,
        );
      },
    );
  }

  /// The list of active toasts in the stack.
  ///
  /// This is a reactive signal that updates when toasts are added or removed.
  @visibleForTesting
  final WritableSignal<List<Toast>> data;

  /// Maps toast IDs to their indices in the stack.
  ///
  /// Used internally for tracking toast positions during animations.
  @visibleForTesting
  final WritableSignal<Map<String, int>> indexToastMap;

  /// Set of toast indices that are marked for deletion.
  ///
  /// Used internally to track toasts that are animating out.
  @visibleForTesting
  final WritableSignal<Set<int>> willDeleteToastIndex;

  /// Set of toast indices that are currently being dragged.
  ///
  /// Used internally to pause auto-dismissal during drag gestures.
  @visibleForTesting
  final WritableSignal<Set<int>> onDragToastIndex;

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
    ZenToast.instance.log(toast);
    data([...data(), toast]);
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
    final index = data().indexOf(toast);
    if (index == -1) {
      return;
    }

    willDeleteToastIndex({...willDeleteToastIndex(), index});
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
class ToastViewer extends StatefulWidget {
  /// Creates a toast viewer widget.
  ///
  /// [alignment] determines where on the screen the toasts appear.
  /// Defaults to [Alignment.topRight].
  ///
  /// [delay] is the duration before a toast automatically dismisses.
  /// Defaults to 2 seconds.
  ///
  /// [visibleCount] is the maximum number of toasts to show when not hovered.
  /// When hovered, all toasts are visible. Defaults to 3.
  ///
  /// [categories] filters which toast categories to display. If null or empty,
  /// all toasts are shown. If provided, only toasts matching one of the
  /// specified categories will be displayed.
  const ToastViewer({
    super.key,
    this.alignment = Alignment.topRight,
    this.delay = const Duration(milliseconds: 2000),
    this.visibleCount = 3,
    this.categories,
  });

  /// Duration before a toast automatically dismisses.
  ///
  /// Auto-dismissal is paused when:
  /// - The user hovers over the toast stack
  /// - The user taps a toast
  /// - The user is dragging a toast
  /// If null, auto-dismissal is disabled.
  final Duration? delay;

  /// Alignment of the toast stack on the screen.
  ///
  /// Common values:
  /// - [Alignment.topRight] - Top right corner (default)
  /// - [Alignment.topLeft] - Top left corner
  /// - [Alignment.bottomRight] - Bottom right corner
  /// - [Alignment.bottomLeft] - Bottom left corner
  /// - [Alignment.topCenter] - Top center
  /// - [Alignment.bottomCenter] - Bottom center
  final Alignment alignment;

  /// Maximum number of toasts visible when not hovered.
  ///
  /// When the user hovers over the toast stack, all toasts become visible.
  /// When not hovered, only the most recent [visibleCount] toasts are shown.
  /// Older toasts are hidden with opacity animations.
  final int visibleCount;

  /// Categories of toasts to display in this viewer.
  ///
  /// If null or empty, all toasts are shown regardless of category.
  /// If provided, only toasts with a category matching one of the specified
  /// categories will be displayed.
  ///
  /// Example:
  /// ```dart
  /// // Show only error and warning toasts
  /// ToastViewer(
  ///   categories: [ToastCategory.error, ToastCategory.warning],
  /// )
  /// ```
  final List<ToastCategory>? categories;

  @override
  State<ToastViewer> createState() => _ToastViewerState();
}

/// A widget that measures its child and updates the toast height dynamically.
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
  final double Function(Toast, ToastProvider) getEffectiveHeight;
  final double width;

  @override
  State<_DynamicHeightToast> createState() => _DynamicHeightToastState();
}

class _DynamicHeightToastState extends State<_DynamicHeightToast> {
  final GlobalKey _measureKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Measure after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureChild());
  }

  @override
  void didUpdateWidget(_DynamicHeightToast oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Re-measure if the toast changed or if we need to re-measure
    if (oldWidget.toast.id != widget.toast.id ||
        (widget.toast.height == null &&
         !widget.toastProvider.measuredHeights().containsKey(widget.toast.id))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureChild());
    }
  }

  void _measureChild() {
    if (widget.toast.height != null) return;

    // Use a small delay to ensure layout is complete
    Future.microtask(() {
      if (!mounted) return;

      final renderObject = _measureKey.currentContext?.findRenderObject();
      if (renderObject != null && renderObject is RenderBox) {
        // Try to get intrinsic height first, fall back to size.height
        double measuredHeight;
        try {
          // Get the intrinsic height if available (works better with Expanded)
          measuredHeight = renderObject.getMaxIntrinsicHeight(widget.width);
          // If intrinsic height is infinite or unreasonable, use actual size
          if (measuredHeight == double.infinity || measuredHeight > 100000) {
            measuredHeight = renderObject.size.height;
          }
        } catch (e) {
          // Fall back to size if intrinsic height fails
          measuredHeight = renderObject.size.height;
        }

        if (measuredHeight > 0 && measuredHeight < 100000) {
          final currentHeights = widget.toastProvider.measuredHeights();
          final existingHeight = currentHeights[widget.toast.id];
          // Update if height changed or if we don't have a measurement yet
          if (existingHeight == null || (existingHeight - measuredHeight).abs() > 0.1) {
            widget.toastProvider.measuredHeights({
              ...currentHeights,
              widget.toast.id: measuredHeight,
            });
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (context) {
        // Watch the measuredHeights signal to rebuild when height is measured
        final measuredHeights = widget.toastProvider.measuredHeights();
        final effectiveHeight = widget.getEffectiveHeight(
          widget.toast,
          widget.toastProvider,
        );

        // If height is null and we haven't measured yet, render without height constraint to measure
        final needsMeasurement = widget.toast.height == null &&
                                 !measuredHeights.containsKey(widget.toast.id);

        if (needsMeasurement) {
          // Phase 1: Render with bounded height constraint for measurement
          // Use LayoutBuilder to get screen height for a reasonable max constraint
          return SizedBox(
            width: widget.width,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Use screen height or a large but reasonable value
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

        // Phase 2: Use measured/effective height for layout
        return SizedBox(
          height: effectiveHeight + widget.toastTheme.gap,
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

class _ToastViewerState extends State<ToastViewer> {
  final isHovered = signal(null, false);
  final paused = signal(null, false);
  late final filteredWillDeleteToastIndex = computed<Set<int>>(context, (_) {
    final toastProvider = ToastProvider.of(context);
    final allToasts = toastProvider.data();
    final willDeleteToastIndex = toastProvider.willDeleteToastIndex();
    return {
      for (final index in willDeleteToastIndex)
        if (isBelongToCategories(allToasts[index])) index,
    };
  });

  Effect? _wipeToastEffect;
  Effect? _periodicDeleteToastEffect;

  Timer? _cleanUpDeleteTimer;
  Timer? _hoverDebounceTimer;
  Timer? _periodicDeleteToastTimer;

  /// Helper method to filter toasts by category and create index mapping
  /// Returns a record with (filteredToasts, filteredToMasterIndexMap)
  ({List<Toast> toasts, Map<int, int> filteredToMasterIndex})
  _filterToastsByCategory(List<Toast> allToasts) {
    if (widget.categories == null || widget.categories!.isEmpty) {
      // No filtering - return all toasts with identity mapping
      return (
        toasts: allToasts,
        filteredToMasterIndex: {
          for (var i in List.generate(allToasts.length, (i) => i)) i: i,
        },
      );
    } else {
      // Filter toasts by category
      final filteredToasts = <Toast>[];
      final indexMap = <int, int>{};

      for (var masterIndex = 0; masterIndex < allToasts.length; masterIndex++) {
        final toast = allToasts[masterIndex];
        if (widget.categories!.contains(toast.category)) {
          indexMap[filteredToasts.length] = masterIndex;
          filteredToasts.add(toast);
        }
      }

      return (toasts: filteredToasts, filteredToMasterIndex: indexMap);
    }
  }

  void _setHoverDebounced(bool value, {Duration? delay}) {
    _hoverDebounceTimer?.cancel();
    if (untrack(paused.call)) return;
    _hoverDebounceTimer = Timer(delay ?? const Duration(milliseconds: 200), () {
      if (!untrack(paused.call)) isHovered(value);
    });
  }

  /// Gets the effective height for a toast.
  ///
  /// Returns the toast's height if provided, otherwise returns the measured
  /// height from the provider, or 0 if not yet measured.
  double _getEffectiveHeight(Toast toast, ToastProvider provider) {
    if (toast.height != null) {
      return toast.height!;
    }
    return provider.measuredHeights()[toast.id] ?? 0.0;
  }

  MotionFunction3Builder<Offset, double, double> _buildToastCard(
    BuildContext context,
    Toast toast,
    int index,
    double width,
  ) {
    final toastTheme =
        Theme.of(context).extension<ToastTheme>() ?? ToastTheme.kDefault;

    return (Offset transform, double scale, double opacity) => Positioned(
      bottom: switch (widget.alignment) {
        Alignment.bottomLeft || Alignment.bottomRight => transform.dy,
        _ => null,
      },
      left: switch (widget.alignment) {
        Alignment.bottomLeft || Alignment.topLeft => transform.dx,
        _ => null,
      },
      top: switch (widget.alignment) {
        Alignment.topLeft || Alignment.topRight => transform.dy,
        _ => null,
      },
      right: switch (widget.alignment) {
        Alignment.bottomRight || Alignment.topRight => transform.dx,
        _ => null,
      },
      width: width - toastTheme.viewerPadding.horizontal,
      child: IgnorePointer(
        ignoring: opacity.clamp(0, 1) == 0,
        child: RepaintBoundary(
          key: ValueKey(toast.id),
          child: Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: opacity.clamp(0, 1),
              child: MouseRegion(
                onEnter: (event) => _setHoverDebounced(true),
                onExit: (event) => _setHoverDebounced(false),
                child: Builder(
                  builder: (context) {
                    final toastProvider = ToastProvider.of(context);

                    final globalPosition = signal(context, Offset.zero);
                    final manualDragPosition = signal(context, 0.0);
                    final onDrag = signal(context, false);

                    return (double userDragPosition, double opacity) {
                      return Transform.translate(
                        offset: Offset(0, userDragPosition),
                        child: Opacity(
                          opacity: opacity.clamp(0, 1),
                          child: GestureDetector(
                            onTap: () {
                              if (isHovered() == false) {
                                paused(!paused());
                              }
                            },
                            onVerticalDragStart: (details) {
                              manualDragPosition(0.0);
                              globalPosition(details.globalPosition);
                              onDrag(true);
                              toastProvider.onDragToastIndex({
                                ...toastProvider.onDragToastIndex(),
                                index,
                              });
                            },
                            onVerticalDragCancel: () {
                              manualDragPosition(0.0);
                              globalPosition(Offset.zero);
                              onDrag(false);
                              toastProvider.onDragToastIndex(
                                {...toastProvider.onDragToastIndex()}
                                  ..remove(index),
                              );
                            },
                            onVerticalDragEnd: (details) {
                              globalPosition(Offset.zero);
                              onDrag(false);
                              toastProvider.onDragToastIndex(
                                {...toastProvider.onDragToastIndex()}
                                  ..remove(index),
                              );

                              if (details.primaryVelocity case final v?) {
                                if ((widget.alignment.y > 0 && v > 50) ||
                                    (widget.alignment.y < 0 && v < 50)) {
                                  toastProvider.hide(toast);
                                } else {
                                  manualDragPosition(0.0);
                                }
                              }
                            },
                            onVerticalDragUpdate: (details) {
                              final delta =
                                  details.globalPosition - globalPosition();
                              manualDragPosition(delta.dy);
                            },
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return _DynamicHeightToast(
                                  toast: toast,
                                  toastProvider: toastProvider,
                                  toastTheme: toastTheme,
                                  alignment: widget.alignment,
                                  getEffectiveHeight: _getEffectiveHeight,
                                  width: constraints.maxWidth,
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    }.motion(
                      MotionArgument.single(
                        manualDragPosition(),
                        switch (onDrag()) {
                          false => const Motion.snappySpring(),
                          true => MotionPresets.instant,
                        },
                      ),
                      MotionArgument.single(switch (manualDragPosition()) {
                        > 20 when widget.alignment.y > 0 => 0.0,
                        < -20 when widget.alignment.y < 0 => 0.0,
                        _ => 1.0,
                      }, const Motion.snappySpring()),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _wipeToastEffect?.dispose();
    _periodicDeleteToastEffect?.dispose();
    super.dispose();
  }

  bool isBelongToCategories(Toast toast) {
    if (widget.categories == null || widget.categories!.isEmpty) return true;
    return widget.categories!.contains(toast.category);
  }

  @override
  Widget build(BuildContext context) {
    final toastProvider = ToastProvider.of(context);

    _wipeToastEffect ??= effect(context, () {
      onEffectCleanup(() => _cleanUpDeleteTimer?.cancel());
      onEffectDispose(() => _cleanUpDeleteTimer?.cancel());
      final deletedIndexes = toastProvider.willDeleteToastIndex();
      final toasts = toastProvider.data();

      if (deletedIndexes.length == toasts.length && deletedIndexes.isNotEmpty) {
        _cleanUpDeleteTimer?.cancel();
        _cleanUpDeleteTimer = null;
        _cleanUpDeleteTimer = Timer(
          const Duration(milliseconds: 250),
          () => batch(() {
            // Clean up measured heights for removed toasts
            final removedToastIds = toasts.map((t) => t.id).toSet();
            final currentHeights = toastProvider.measuredHeights();
            final cleanedHeights = Map<String, double>.fromEntries(
              currentHeights.entries.where(
                (entry) => !removedToastIds.contains(entry.key),
              ),
            );
            toastProvider.measuredHeights(cleanedHeights);

            toastProvider.data([]);
            toastProvider.willDeleteToastIndex({});
          }),
        );
      }
    });
    _periodicDeleteToastEffect ??= effect(context, () {
      onEffectCleanup(() => _periodicDeleteToastTimer?.cancel());
      onEffectDispose(() => _periodicDeleteToastTimer?.cancel());

      /// Retrigger effect when willDeleteToastIndex changes
      final _ = filteredWillDeleteToastIndex();
      final _ = toastProvider.data();
      final dragged = toastProvider.onDragToastIndex().isNotEmpty;
      final paused = this.paused();
      if (dragged || paused) return;
      if (widget.delay == null) return;

      _periodicDeleteToastTimer = Timer(widget.delay!, () {
        final allToasts = untrack(toastProvider.data.call);
        final willDeleteToastIndex = untrack(filteredWillDeleteToastIndex.call);
        if (allToasts.isEmpty) return;

        // Use helper to filter toasts
        final filtered = _filterToastsByCategory(allToasts);
        if (filtered.toasts.isEmpty) return;

        // Find the first visible toast that's not marked for deletion
        for (final entry in filtered.filteredToMasterIndex.entries) {
          final masterIndex = entry.value;
          if (!willDeleteToastIndex.contains(masterIndex)) {
            toastProvider.hide(allToasts[masterIndex]);
            break;
          }
        }
      });
    });

    final theme = Theme.of(context);
    final toastTheme = theme.extension<ToastTheme>() ?? ToastTheme.kDefault;

    final allToasts = watch(context, toastProvider.data.call);

    // Use helper to filter toasts by category
    final filtered = _filterToastsByCategory(allToasts);
    final toasts = filtered.toasts;
    final filteredToMasterIndex = filtered.filteredToMasterIndex;

    int calculatePositionedIndex(int filteredIndex, int masterIndex) {
      final deletedIndexes = filteredWillDeleteToastIndex();
      int deletedIndexesGreaterThanMasterIndexCount = 0;
      for (final masterDeletedIndex in deletedIndexes) {
        if (masterDeletedIndex > masterIndex) {
          deletedIndexesGreaterThanMasterIndexCount++;
        }
      }

      return toasts.length -
          filteredIndex -
          deletedIndexesGreaterThanMasterIndexCount -
          1;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;

        final width = size.width < 600.0 ? size.width : 400.0;

        return Align(
          alignment: widget.alignment,
          child: Padding(
            padding: toastTheme.viewerPadding,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final (filteredIndex, toast) in toasts.indexed)
                  SignalBuilder(
                    builder: (context) {
                      final masterIndex = filteredToMasterIndex[filteredIndex]!;
                      final positionedIndex = calculatePositionedIndex(
                        filteredIndex,
                        masterIndex,
                      );
                      final indexToast = writableComputed<int>(
                        context,
                        get:
                            (old) =>
                                toastProvider.indexToastMap()[toast.id] ?? -1,
                        set:
                            (value) => toastProvider.indexToastMap({
                              ...toastProvider.indexToastMap(),
                              toast.id: value,
                            }),
                      );
                      effect(context, () async {
                        if (indexToast() == -1) {
                          await Future.delayed(Durations.medium2);
                          indexToast(masterIndex);
                        }
                      });

                      final isMarkDeleted = filteredWillDeleteToastIndex()
                          .contains(masterIndex);
                      final isFirstAppear = indexToast() == -1;
                      final hovered = isHovered() || paused();
                      final gap = toastTheme.gap;

                      double calculateHeight() {
                        double height = 0;
                        List<Toast> visualToasts = [];
                        for (var i = toasts.length - 1; i >= 0; i--) {
                          final masterIndexForI = filteredToMasterIndex[i]!;
                          if (filteredWillDeleteToastIndex() //
                              .contains(masterIndexForI)) {
                            continue;
                          }
                          visualToasts.add(toasts[i]);
                        }

                        for (var i = 0; i < positionedIndex; i++) {
                          final effectiveHeight = _getEffectiveHeight(
                            visualToasts[i],
                            toastProvider,
                          );
                          height +=
                              hovered ? effectiveHeight + gap : gap;
                        }
                        return height;
                      }

                      final effectiveToastHeight = _getEffectiveHeight(
                        toast,
                        toastProvider,
                      );

                      final transformY = switch (hovered) {
                        _ when isFirstAppear => -34.0,
                        _ when isMarkDeleted =>
                          -(effectiveToastHeight + toastTheme.gap * 2) +
                              calculateHeight(),
                        _ => calculateHeight(),
                      };

                      final scale = switch (hovered) {
                        _ when isFirstAppear => 0.97,
                        true => 1.0,
                        false => 1.0 - 0.03 * positionedIndex,
                      };
                      final opacity = switch (hovered) {
                        _ when isMarkDeleted => 0.0,
                        _ when isFirstAppear => 0.0,
                        _ when positionedIndex >= widget.visibleCount => 0.0,
                        true => 1.0,
                        false => 1.0,
                      };

                      return _buildToastCard(
                        context,
                        toast,
                        masterIndex,
                        width,
                      ).motion(
                        MotionArgument.offset(
                          Offset(0.0, transformY),
                          switch (isFirstAppear) {
                            true => const CurvedMotion(
                              Durations.medium1,
                              Curves.easeOutExpo,
                            ),
                            false => const Motion.snappySpring(
                              duration: Duration(milliseconds: 500),
                            ),
                          },
                        ),
                        MotionArgument.single(scale, switch (isFirstAppear) {
                          true => (const Motion.snappySpring()).segment(
                            length: 0.1,
                          ),
                          false => const Motion.snappySpring(
                            duration: Duration(milliseconds: 500),
                          ),
                        }),
                        MotionArgument.single(opacity, switch (isFirstAppear) {
                          true => (const Motion.linear(Durations.medium1)),
                          false => const Motion.snappySpring(),
                        }),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
