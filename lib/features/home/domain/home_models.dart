import 'package:flutter/foundation.dart';

enum StoryRingTone {
  accent,
  primary,
  subtle,
}

@immutable
class FolderStory {
  const FolderStory({
    required this.id,
    required this.label,
    required this.ringTone,
    this.imageAsset,
    this.usesLibraryIcon = false,
  });

  final String id;
  final String label;
  final StoryRingTone ringTone;
  final String? imageAsset;
  final bool usesLibraryIcon;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is FolderStory &&
            other.id == id &&
            other.label == label &&
            other.ringTone == ringTone &&
            other.imageAsset == imageAsset &&
            other.usesLibraryIcon == usesLibraryIcon);
  }

  @override
  int get hashCode =>
      Object.hash(id, label, ringTone, imageAsset, usesLibraryIcon);
}

@immutable
class ReelFeedPost {
  const ReelFeedPost({
    required this.id,
    required this.folderName,
    required this.subtitle,
    required this.avatarAsset,
    required this.previewAsset,
    required this.aspectRatio,
    required this.durationLabel,
    required this.showAudioToggle,
    required this.showFooterActions,
    required this.showBottomBorder,
    this.fileName,
    this.fileSpecs,
    this.isLiked = false,
    this.isSaved = false,
    this.isMuted = false,
  });

  final String id;
  final String folderName;
  final String subtitle;
  final String avatarAsset;
  final String previewAsset;
  final double aspectRatio;
  final String durationLabel;
  final bool showAudioToggle;
  final bool showFooterActions;
  final bool showBottomBorder;
  final String? fileName;
  final String? fileSpecs;
  final bool isLiked;
  final bool isSaved;
  final bool isMuted;

  ReelFeedPost copyWith({
    bool? isLiked,
    bool? isSaved,
    bool? isMuted,
  }) {
    return ReelFeedPost(
      id: id,
      folderName: folderName,
      subtitle: subtitle,
      avatarAsset: avatarAsset,
      previewAsset: previewAsset,
      aspectRatio: aspectRatio,
      durationLabel: durationLabel,
      showAudioToggle: showAudioToggle,
      showFooterActions: showFooterActions,
      showBottomBorder: showBottomBorder,
      fileName: fileName,
      fileSpecs: fileSpecs,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
      isMuted: isMuted ?? this.isMuted,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ReelFeedPost &&
            other.id == id &&
            other.folderName == folderName &&
            other.subtitle == subtitle &&
            other.avatarAsset == avatarAsset &&
            other.previewAsset == previewAsset &&
            other.aspectRatio == aspectRatio &&
            other.durationLabel == durationLabel &&
            other.showAudioToggle == showAudioToggle &&
            other.showFooterActions == showFooterActions &&
            other.showBottomBorder == showBottomBorder &&
            other.fileName == fileName &&
            other.fileSpecs == fileSpecs &&
            other.isLiked == isLiked &&
            other.isSaved == isSaved &&
            other.isMuted == isMuted);
  }

  @override
  int get hashCode => Object.hash(
        id,
        folderName,
        subtitle,
        avatarAsset,
        previewAsset,
        aspectRatio,
        durationLabel,
        showAudioToggle,
        showFooterActions,
        showBottomBorder,
        fileName,
        fileSpecs,
        isLiked,
        isSaved,
        isMuted,
      );
}

@immutable
class HomeState {
  const HomeState({
    required this.selectedStoryId,
    required this.stories,
    required this.posts,
  });

  final String selectedStoryId;
  final List<FolderStory> stories;
  final List<ReelFeedPost> posts;

  HomeState copyWith({
    String? selectedStoryId,
    List<FolderStory>? stories,
    List<ReelFeedPost>? posts,
  }) {
    return HomeState(
      selectedStoryId: selectedStoryId ?? this.selectedStoryId,
      stories: stories ?? this.stories,
      posts: posts ?? this.posts,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is HomeState &&
            other.selectedStoryId == selectedStoryId &&
            listEquals(other.stories, stories) &&
            listEquals(other.posts, posts));
  }

  @override
  int get hashCode => Object.hash(
        selectedStoryId,
        Object.hashAll(stories),
        Object.hashAll(posts),
      );
}
