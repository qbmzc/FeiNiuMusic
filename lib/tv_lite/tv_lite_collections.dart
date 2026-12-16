import 'package:flutter/material.dart';

import '../app/services/feiniu/api_client.dart';
import '../app/services/feiniu/api_models.dart';
import '../app/services/feiniu/playlist_service.dart';
import '../app/state/song_state.dart';
import 'tv_lite_focusable.dart';
import 'tv_lite_song_list.dart';
import 'tv_lite_widgets.dart';

/// 歌单、专辑、歌手在精简版里都只是「一组歌」：列表里一行封面 + 名称 +
/// 歌曲数，确认键打开该组的歌曲页。
class TvLiteCollection {
  final String name;
  final String? coverId;
  final int? updatedAt;
  final int? trackCount;
  final IconData fallbackIcon;

  /// 歌手头像用圆形，和专辑、歌单的方形封面区分。
  final bool roundCover;
  final TvLiteTrackPageLoader tracks;

  const TvLiteCollection({
    required this.name,
    required this.tracks,
    this.coverId,
    this.updatedAt,
    this.trackCount,
    this.fallbackIcon = Icons.album_rounded,
    this.roundCover = false,
  });

  factory TvLiteCollection.playlist(FeiNiuPlaylist playlist) {
    return TvLiteCollection(
      name: playlist.name,
      coverId: playlist.coverId,
      updatedAt: playlist.updatedAt,
      trackCount: playlist.trackCount,
      fallbackIcon: Icons.queue_music_rounded,
      tracks: (page, size) => FeiNiuApiClient.instance.getPlaylistTracks(
        playlistGUID: playlist.guid,
        page: page,
        size: size,
      ),
    );
  }

  factory TvLiteCollection.album(FeiNiuAlbum album) {
    return TvLiteCollection(
      name: album.name,
      coverId: album.coverId,
      trackCount: album.trackCount,
      tracks: (page, size) => FeiNiuApiClient.instance.getAlbumTracks(
        albumGUID: album.guid,
        page: page,
        size: size,
      ),
    );
  }

  factory TvLiteCollection.artist(FeiNiuArtist artist) {
    return TvLiteCollection(
      name: artist.name,
      coverId: artist.coverId,
      trackCount: artist.trackCount,
      fallbackIcon: Icons.person_rounded,
      roundCover: true,
      tracks: (page, size) => FeiNiuApiClient.instance.getArtistTracks(
        artistGUID: artist.guid,
        page: page,
        size: size,
      ),
    );
  }
}

/// 歌单接口一次返回全部（数量通常不多），包成只有一页的分页数据。
TvLitePaged<TvLiteCollection> tvLitePlaylists() {
  return TvLitePaged((page, _) async {
    if (page > 1) return const FeiNiuPageData(list: [], total: 0);
    final playlists = await FeiNiuPlaylistService.instance.getPlaylistList();
    return FeiNiuPageData(
      list: playlists.map(TvLiteCollection.playlist).toList(),
      total: playlists.length,
    );
  });
}

TvLitePaged<TvLiteCollection> tvLiteAlbums() {
  return TvLitePaged((page, size) async {
    final data = await FeiNiuApiClient.instance.getAlbumList(
      page: page,
      size: size,
    );
    return FeiNiuPageData(
      list: data.list.map(TvLiteCollection.album).toList(),
      total: data.total,
    );
  });
}

TvLitePaged<TvLiteCollection> tvLiteArtists() {
  return TvLitePaged((page, size) async {
    final data = await FeiNiuApiClient.instance.getArtistList(
      page: page,
      size: size,
    );
    return FeiNiuPageData(
      list: data.list.map(TvLiteCollection.artist).toList(),
      total: data.total,
    );
  });
}

/// 歌单 / 专辑 / 歌手列表。
class TvLiteCollectionList extends StatelessWidget {
  final TvLitePaged<TvLiteCollection> controller;
  final String emptyText;
  final ValueChanged<TvLiteCollection> onOpen;

  const TvLiteCollectionList({
    super.key,
    required this.controller,
    required this.emptyText,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return TvLitePagedListView<TvLiteCollection>(
      controller: controller,
      emptyText: emptyText,
      itemBuilder: (context, items, index) =>
          TvLiteCollectionRow(collection: items[index], onOpen: onOpen),
    );
  }
}

class TvLiteCollectionRow extends StatelessWidget {
  final TvLiteCollection collection;
  final ValueChanged<TvLiteCollection> onOpen;

  const TvLiteCollectionRow({
    super.key,
    required this.collection,
    required this.onOpen,
  });

  static const double _coverSize = 48;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = collection.trackCount;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: TvLiteFocusable(
        onSelect: () => onOpen(collection),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            TvLiteCover(
              coverId: collection.coverId,
              updatedAt: collection.updatedAt,
              size: _coverSize,
              radius: collection.roundCover ? _coverSize / 2 : 8,
              fallbackIcon: collection.fallbackIcon,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                collection.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (count != null && count > 0)
              Text(
                '$count 首',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 一组歌的歌曲页（歌单 / 专辑 / 歌手共用）。
class TvLiteCollectionPage extends StatefulWidget {
  final TvLiteCollection collection;
  final void Function(List<SongEntity> songs, int index) onPlay;

  const TvLiteCollectionPage({
    super.key,
    required this.collection,
    required this.onPlay,
  });

  @override
  State<TvLiteCollectionPage> createState() => _TvLiteCollectionPageState();
}

class _TvLiteCollectionPageState extends State<TvLiteCollectionPage> {
  late final TvLitePagedSongs _songs = TvLitePagedSongs(
    widget.collection.tracks,
  );

  @override
  void dispose() {
    _songs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 12),
              child: Text(
                widget.collection.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: TvLiteSongList(
                  controller: _songs,
                  onPlay: widget.onPlay,
                  autofocusFirst: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
