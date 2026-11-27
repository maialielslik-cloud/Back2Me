import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../main.dart';
import '../models/post_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import 'my_posts_screen.dart';
import 'chats_screen.dart';
import 'profile_setup_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIdx = 0;
  int _myPostsKey = 0;
  int _feedKey = 0;
  UserModel? _user;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final u = await FirebaseService.getCurrentUser();
    if (mounted) setState(() => _user = u);
  }

  void _onNav(int idx) {
    setState(() {
      if (idx == 1) _myPostsKey++;
      _navIdx = idx;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _navIdx,
            children: [
              _FeedPage(
                key: ValueKey('feed$_feedKey'),
                user: _user,
                onProfileTap: () => _onNav(1), // يفتح My Posts (البروفايل + اللوج أوت)
              ),
              MyPostsScreen(key: ValueKey(_myPostsKey), user: _user),
              const ChatsScreen(),
            ],
          ),
          if (_navIdx == 1)
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.small(
                heroTag: 'editProfile',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfileSetupScreen(isEditMode: true),
                  ),
                ).then((_) => _loadUser()),
                backgroundColor: AppTheme.surface,
                foregroundColor: AppTheme.primary,
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppTheme.border)),
                child: const Icon(Icons.edit_outlined, size: 18),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'addPost',
        onPressed: () =>
            Navigator.pushNamed(context, '/create-post', arguments: null)
                .then((_) => setState(() {
              _myPostsKey++;
              _feedKey++;
            })),
        backgroundColor: AppTheme.primary,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 32),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _BottomBar(
        currentIndex: _navIdx,
        onTap: _onNav,
      ),
    );
  }
}

// ─── Bottom Nav ───────────────────────────────────────────────────────────────
class _BottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      color: AppTheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      padding: EdgeInsets.zero,
      height: 64,
      child: Row(
        children: [
          Expanded(
            child: _NavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                active: currentIndex == 0,
                onTap: () => onTap(0)),
          ),
          Expanded(
            child: _NavItem(
                icon: Icons.bookmark_border_rounded,
                label: 'My Posts',
                active: currentIndex == 1,
                onTap: () => onTap(1)),
          ),
          const SizedBox(width: 72), // space for the center button
          Expanded(
            flex: 2,
            child: StreamBuilder<bool>(
              stream: FirebaseService.hasUnreadStream(),
              initialData: false,
              builder: (_, snap) => _NavItem(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Chats',
                active: currentIndex == 2,
                showBadge: snap.data == true && currentIndex != 2,
                onTap: () => onTap(2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool showBadge;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppTheme.primary : AppTheme.txtSec;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: color, size: 24),
              if (showBadge)
                Positioned(
                  top: -3,
                  right: -4,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.surface, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
        ],
      ),
    );
  }
}

// ─── Feed Page ────────────────────────────────────────────────────────────────
class _FeedPage extends StatefulWidget {
  final UserModel? user;
  final VoidCallback? onProfileTap;
  const _FeedPage({super.key, this.user, this.onProfileTap});
  @override
  State<_FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<_FeedPage> {
  List<PostModel> _allPosts = [];
  List<PostModel> _filtered = [];
  String _query = '';
  String? _catFilter;
  String? _areaFilter;
  String _typeFilter = 'all';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final posts = await FirebaseService.getPosts();
      if (!mounted) return;
      setState(() {
        _allPosts = posts;
        _loading = false;
        _applyFilters();
      });
    } catch (e) {
      debugPrint('Feed load error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  // Pure function: call it inside setState.
  void _applyFilters() {
    var list = _allPosts.where((p) => p.status != 'resolved').toList();
    if (_typeFilter != 'all') {
      list = list.where((p) => p.type == _typeFilter).toList();
    }
    if (_catFilter != null) {
      list = list.where((p) => p.category == _catFilter).toList();
    }
    if (_areaFilter != null) {
      list = list.where((p) => p.area == _areaFilter).toList();
    }
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      list = list
          .where((p) =>
      p.itemName.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q))
          .toList();
    }
    _filtered = list;
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(
        area: _areaFilter,
        onApply: (area) => setState(() {
          _areaFilter = area;
          _applyFilters();
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasAreaFilter = _areaFilter != null;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppTheme.primary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ── Header ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hey, ${widget.user?.name.split(' ').first ?? 'Student'} 👋',
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.txtPri),
                            ),
                            const Text('Find or report items on campus',
                                style: TextStyle(
                                    fontSize: 13, color: AppTheme.txtSec)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          debugPrint(
                              'avatar tapped, callback null? ${widget.onProfileTap == null}');
                          widget.onProfileTap?.call();
                        },
                        child: _AvatarChip(
                          name: widget.user?.name ?? 'U',
                          imageUrl: widget.user?.profileImageUrl ?? '',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // ── Search + area filter ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          onChanged: (v) => setState(() {
                            _query = v;
                            _applyFilters();
                          }),
                          decoration: InputDecoration(
                            hintText: 'Search items...',
                            prefixIcon:
                            const Icon(Icons.search_rounded, size: 22),
                            contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                            filled: true,
                            fillColor: AppTheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                              const BorderSide(color: AppTheme.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                              const BorderSide(color: AppTheme.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                  color: AppTheme.primary, width: 2),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: _showFilterSheet,
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: hasAreaFilter
                                ? AppTheme.primary
                                : AppTheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Icon(
                            Icons.location_on_outlined,
                            color:
                            hasAreaFilter ? Colors.white : AppTheme.txtSec,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // ── Type chips ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Row(
                    children: [
                      for (final t in const [
                        ['All', 'all'],
                        ['🔴 Lost', 'lost'],
                        ['🟢 Found', 'found'],
                      ]) ...[
                        _Chip(
                          label: t[0],
                          active: _typeFilter == t[1],
                          onTap: () => setState(() {
                            _typeFilter = t[1];
                            _applyFilters();
                          }),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),
              // ── Category chips (horizontal) ──
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                    children: [
                      _Chip(
                        label: 'All categories',
                        active: _catFilter == null,
                        small: true,
                        onTap: () => setState(() {
                          _catFilter = null;
                          _applyFilters();
                        }),
                      ),
                      for (final c in AppK.categories) ...[
                        const SizedBox(width: 8),
                        _Chip(
                          label: c,
                          active: _catFilter == c,
                          small: true,
                          onTap: () => setState(() {
                            _catFilter = _catFilter == c ? null : c;
                            _applyFilters();
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                  child: Text(
                    '${_filtered.length} item${_filtered.length == 1 ? '' : 's'} found',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.txtSec),
                  ),
                ),
              ),
              if (_loading)
                const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                        child:
                        CircularProgressIndicator(color: AppTheme.primary)))
              else if (_filtered.isEmpty)
                const SliverFillRemaining(
                    hasScrollBody: false, child: _EmptyState())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (ctx, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: PostCard(
                          post: _filtered[i],
                          onTap: () => Navigator.pushNamed(
                              context, '/post-detail',
                              arguments: _filtered[i])
                              .then((_) => _load()),
                        ),
                      ),
                      childCount: _filtered.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool active;
  final bool small;
  final VoidCallback onTap;
  const _Chip({
    required this.label,
    required this.active,
    required this.onTap,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
            horizontal: small ? 14 : 16, vertical: small ? 6 : 8),
        decoration: BoxDecoration(
          color: active ? AppTheme.primary : AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border:
          Border.all(color: active ? AppTheme.primary : AppTheme.border),
        ),
        child: Center(
          child: Text(label,
              style: TextStyle(
                  fontSize: small ? 12 : 13,
                  fontWeight: FontWeight.w600,
                  color: active ? Colors.white : AppTheme.txtSec)),
        ),
      ),
    );
  }
}

class _AvatarChip extends StatelessWidget {
  final String name;
  final String imageUrl;
  const _AvatarChip({required this.name, this.imageUrl = ''});

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl.isNotEmpty;
    return CircleAvatar(
      radius: 22,
      backgroundColor: AppTheme.primary.withOpacity(0.15),
      backgroundImage: hasImage ? NetworkImage(imageUrl) : null,
      onBackgroundImageError: hasImage ? (_, __) {} : null,
      child: hasImage
          ? null
          : Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'U',
        style: const TextStyle(
            color: AppTheme.primary,
            fontWeight: FontWeight.w700,
            fontSize: 18),
      ),
    );
  }
}

// ─── Post Card ────────────────────────────────────────────────────────────────
class PostCard extends StatelessWidget {
  final PostModel post;
  final VoidCallback? onTap;
  const PostCard({super.key, required this.post, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isLost = post.type == 'lost';
    final typeColor = isLost ? AppTheme.lost : AppTheme.found;
    final typeLabel = isLost ? 'LOST' : 'FOUND';
    final hasImages = post.images.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 4),
            )
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image / placeholder with overlay badges ──
            SizedBox(
              height: 170,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasImages)
                    Image.network(
                      post.images.first,
                      fit: BoxFit.cover,
                      loadingBuilder: (ctx, child, progress) => progress == null
                          ? child
                          : Container(
                        color: AppTheme.border.withOpacity(0.5),
                        child: const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.primary),
                          ),
                        ),
                      ),
                      errorBuilder: (_, __, ___) => _Placeholder(
                          category: post.category, color: typeColor),
                    )
                  else
                    _Placeholder(category: post.category, color: typeColor),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: typeColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(typeLabel,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6)),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.schedule_rounded,
                              size: 12, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(timeago.format(post.timestamp),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // ── Details ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(post.itemName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.txtPri)),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(post.category,
                            style: const TextStyle(
                                color: AppTheme.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    post.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, color: AppTheme.txtSec, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 15, color: AppTheme.txtSec),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(post.area,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13, color: AppTheme.txtSec)),
                      ),
                      const SizedBox(width: 14),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _colorFromName(post.color),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.border),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(post.color,
                          style: const TextStyle(
                              fontSize: 13, color: AppTheme.txtSec)),
                      const Spacer(),
                      _StatusBadge(status: post.status),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  final String category;
  final Color color;
  const _Placeholder({required this.category, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color.withOpacity(0.10),
      child: Center(
        child: Icon(_categoryIcon(category),
            size: 56, color: color.withOpacity(0.45)),
      ),
    );
  }
}

IconData _categoryIcon(String category) {
  final c = category.toLowerCase();
  if (c.contains('mobile') || c.contains('phone')) {
    return Icons.smartphone_rounded;
  }
  if (c.contains('wallet') || c.contains('card') || c.contains('money')) {
    return Icons.account_balance_wallet_outlined;
  }
  if (c.contains('key')) return Icons.vpn_key_outlined;
  if (c.contains('bag')) return Icons.backpack_outlined;
  if (c.contains('book') || c.contains('note')) return Icons.menu_book_outlined;
  if (c.contains('laptop') || c.contains('electronic')) {
    return Icons.laptop_mac_rounded;
  }
  if (c.contains('id')) return Icons.badge_outlined;
  if (c.contains('cloth') || c.contains('jacket')) {
    return Icons.checkroom_outlined;
  }
  if (c.contains('bottle')) return Icons.local_drink_outlined;
  return Icons.inventory_2_outlined;
}

Color _colorFromName(String name) {
  const map = {
    'Black': Colors.black87,
    'White': Colors.white,
    'Red': Colors.red,
    'Blue': Colors.blue,
    'Green': Colors.green,
    'Yellow': Colors.yellow,
    'Brown': Colors.brown,
    'Grey': Colors.grey,
    'Pink': Colors.pink,
    'Orange': Colors.orange,
  };
  return map[name] ?? Colors.blueGrey;
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});
  @override
  Widget build(BuildContext context) {
    Color c;
    switch (status) {
      case 'claimed':
        c = Colors.orange;
        break;
      case 'resolved':
        c = AppTheme.found;
        break;
      default:
        c = AppTheme.primary;
    }
    final label =
    status.isEmpty ? 'Active' : status[0].toUpperCase() + status.substring(1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.search_off_rounded,
            size: 72, color: AppTheme.txtSec.withOpacity(0.4)),
        const SizedBox(height: 16),
        const Text('No items found',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.txtPri)),
        const SizedBox(height: 6),
        const Text('Try adjusting your filters',
            style: TextStyle(fontSize: 14, color: AppTheme.txtSec)),
      ],
    ),
  );
}

// ─── Area filter sheet ───────────────────────────────────────────────────────
class _FilterSheet extends StatefulWidget {
  final String? area;
  final void Function(String? area) onApply;
  const _FilterSheet({this.area, required this.onApply});
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  String? _area;

  @override
  void initState() {
    super.initState();
    _area = widget.area;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Campus Area',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.txtPri)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppK.areas.map((a) {
              final active = _area == a;
              return GestureDetector(
                onTap: () => setState(() => _area = active ? null : a),
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? AppTheme.primary : AppTheme.bg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: active ? AppTheme.primary : AppTheme.border),
                  ),
                  child: Text(a,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: active ? Colors.white : AppTheme.txtSec)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    widget.onApply(null);
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    side: const BorderSide(color: AppTheme.border),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Clear',
                      style: TextStyle(color: AppTheme.txtSec)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    widget.onApply(_area);
                    Navigator.pop(context);
                  },
                  style:
                  ElevatedButton.styleFrom(minimumSize: const Size(0, 50)),
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}