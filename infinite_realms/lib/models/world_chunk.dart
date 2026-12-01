import 'dart:ui' as ui;
import '../core/config/game_config.dart';
import 'biome_type.dart';
import 'world_prop.dart';

class ChunkCoord {
  final int x;
  final int y;

  const ChunkCoord(this.x, this.y);

  String get key => '$x:$y';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChunkCoord && runtimeType == other.runtimeType && x == other.x && y == other.y;

  @override
  int get hashCode => x.hashCode ^ (y.hashCode * 31);
}

class WorldChunk {
  final ChunkCoord coord;
  final List<List<BiomeType>> tiles; // [localY][localX]
  final List<List<double>> detailMap; // [localY][localX] for subtle tile variations
  final List<WorldProp> props;
  ui.Picture? cachedTerrainPicture;

  WorldChunk({
    required this.coord,
    required this.tiles,
    required this.detailMap,
    required this.props,
    this.cachedTerrainPicture,
  });

  double get worldLeft => coord.x * GameConfig.chunkPixelSize;
  double get worldTop => coord.y * GameConfig.chunkPixelSize;

  BiomeType getTile(int localX, int localY) {
    return tiles[localY.clamp(0, GameConfig.chunkSize - 1)]
        [localX.clamp(0, GameConfig.chunkSize - 1)];
  }

  void dispose() {
    cachedTerrainPicture?.dispose();
    cachedTerrainPicture = null;
  }
}