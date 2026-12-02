import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/home/domain/home_models.dart';

const List<FolderStory> _initialStories = [
  FolderStory(
    id: 'all',
    label: 'All Videos',
    ringTone: StoryRingTone.accent,
    usesLibraryIcon: true,
  ),
  FolderStory(
    id: 'camera',
    label: 'Camera',
    ringTone: StoryRingTone.primary,
    imageAsset: 'assets/images/folder_camera.png',
  ),
  FolderStory(
    id: 'trips',
    label: 'Trips',
    ringTone: StoryRingTone.primary,
    imageAsset: 'assets/images/folder_trips.png',
  ),
  FolderStory(
    id: 'screen_rec',
    label: 'Screen Rec',
    ringTone: StoryRingTone.subtle,
    imageAsset: 'assets/images/folder_screen_rec.png',
  ),
  FolderStory(
    id: 'downloads',
    label: 'Downloads',
    ringTone: StoryRingTone.subtle,
    imageAsset: 'assets/images/folder_downloads.png',
  ),
];

const List<ReelFeedPost> _initialPosts = [
  ReelFeedPost(
    id: 'bigsur',
    folderName: 'Camera',
    subtitle: 'DCIM/Camera · Nov 18, 2026',
    avatarAsset: 'assets/images/folder_camera.png',
    previewAsset: 'assets/images/post_bigsur.png',
    aspectRatio: 4 / 5,
    durationLabel: '00:24',
    showAudioToggle: true,
    showFooterActions: true,
    showBottomBorder: true,
    fileName: 'BigSur_Coast_4K.mp4',
    fileSpecs: '4K · 60fps · 48.2 MB',
  ),
  ReelFeedPost(
    id: 'tokyo',
    folderName: 'Trips',
    subtitle: 'Movies/Trips · Nov 14, 2026',
    avatarAsset: 'assets/images/folder_trips.png',
    previewAsset: 'assets/images/post_tokyo.png',
    aspectRatio: 4 / 3,
    durationLabel: '00:31',
    showAudioToggle: false,
    showFooterActions: false,
    showBottomBorder: false,
  ),
];

final class HomeNotifier extends Notifier<HomeState> {
  @override
  HomeState build() {
    return const HomeState(
      selectedStoryId: 'all',
      stories: _initialStories,
      posts: _initialPosts,
    );
  }

  void selectStory(String storyId) {
    if (state.selectedStoryId == storyId) return;
    state = state.copyWith(selectedStoryId: storyId);
  }

  void toggleLike(String postId) {
    state = state.copyWith(
      posts: [
        for (final post in state.posts)
          if (post.id == postId)
            post.copyWith(isLiked: !post.isLiked)
          else
            post,
      ],
    );
  }

  void toggleSave(String postId) {
    state = state.copyWith(
      posts: [
        for (final post in state.posts)
          if (post.id == postId)
            post.copyWith(isSaved: !post.isSaved)
          else
            post,
      ],
    );
  }

  void toggleMute(String postId) {
    state = state.copyWith(
      posts: [
        for (final post in state.posts)
          if (post.id == postId)
            post.copyWith(isMuted: !post.isMuted)
          else
            post,
      ],
    );
  }
}

final homeNotifierProvider =
    NotifierProvider<HomeNotifier, HomeState>(HomeNotifier.new);
