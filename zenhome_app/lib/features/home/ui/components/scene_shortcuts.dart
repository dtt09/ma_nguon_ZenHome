import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';

/// Only the scene list owns reordering. A full row of shortcuts must not
/// intercept horizontal swipes intended for the page underneath it.
class SceneShortcuts extends StatefulWidget {
  const SceneShortcuts({
    super.key,
    required this.count,
    required this.buildTile,
    required this.onReorder,
  });

  final int count;
  final IndexedWidgetBuilder buildTile;
  final ReorderCallback onReorder;

  @override
  State<SceneShortcuts> createState() => _SceneShortcutsState();
}

class _SceneShortcutsState extends State<SceneShortcuts> {
  final _horizontal = ScrollController();

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    final buildTile = widget.buildTile;
    final onReorder = widget.onReorder;
    if (count == 0) return const SizedBox.shrink();
    if (count == 1) return buildTile(context, 0);
    final scale = MediaQuery.textScalerOf(context);
    const gap = 10.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final minimum = 68 + scale.scale(14) * 5;
        final columns = ((width + gap) ~/ (minimum + gap)).clamp(1, 4);
        final slots = count.clamp(1, columns);
        final tileWidth = (width - gap * (slots - 1)) / slots;
        if (columns == 1) {
          return ReorderableListView.builder(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count,
            onReorderItem: onReorder,
            itemBuilder: (context, index) {
              final tile = buildTile(context, index);
              return Padding(
                key: ValueKey(tile.key),
                padding: EdgeInsets.only(bottom: index + 1 < count ? gap : 0),
                child: tile,
              );
            },
          );
        }
        final scrollable = count > columns;
        final row = ReorderableListView.builder(
          scrollDirection: Axis.horizontal,
          scrollController: _horizontal,
          physics: scrollable ? null : const NeverScrollableScrollPhysics(),
          itemCount: count,
          onReorderItem: onReorder,
          itemBuilder: (context, index) {
            final tile = buildTile(context, index);
            return Padding(
              key: ValueKey(tile.key),
              padding: EdgeInsetsDirectional.only(
                end: index + 1 < count ? gap : 0,
              ),
              child: SizedBox(width: tileWidth, child: tile),
            );
          },
        );
        return SizedBox(
          height:
              68 +
              scale.scale(14) * 2.6 +
              scale.scale(12) * 1.4 +
              (scrollable ? 10 : 0),
          child: scrollable
              ? Scrollbar(
                  controller: _horizontal,
                  thumbVisibility: true,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: row,
                  ),
                )
              : row,
        );
      },
    );
  }
}

class SceneShortcutTile extends StatelessWidget {
  const SceneShortcutTile({
    super.key,
    required this.name,
    required this.icon,
    required this.tint,
    required this.isShared,
    required this.actionCount,
    required this.onRun,
    required this.onOptions,
  });

  final String name;
  final IconData icon;
  final Color tint;
  final bool isShared;
  final int actionCount;
  final VoidCallback onRun;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? AppColors.darkText : AppColors.lightText;
    final muted = dark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final accent = Color.lerp(
      tint,
      dark ? Colors.white : AppColors.lightText,
      dark ? 0.45 : 0.25,
    )!;
    final privacy = context.tr(isShared ? 'shared' : 'private');
    final count = context.l10n.sceneActionCount(actionCount);
    return Material(
      color: Color.alphaBlend(
        tint.withValues(alpha: dark ? .10 : .045),
        dark ? const Color(0xff101d2c) : Colors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tint.withValues(alpha: dark ? .35 : .16)),
      ),
      child: InkWell(
        onTap: onRun,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 2, 4, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: dark ? .24 : .10),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(7),
                      child: Icon(icon, size: 21, color: accent),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: "${context.tr('scene_options')} · $name",
                    onPressed: onOptions,
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(48),
                    ),
                    icon: Icon(LucideIcons.ellipsis, color: muted, size: 20),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    isShared ? LucideIcons.globe : LucideIcons.lockKeyhole,
                    semanticLabel: privacy,
                    color: muted,
                    size: 13,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      count,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
