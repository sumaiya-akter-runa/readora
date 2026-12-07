import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import 'legal_texts.dart';

/// kind: 'privacy' | 'terms' | 'about'
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.kind});
  final String kind;

  @override
  Widget build(BuildContext context) {
    final title = context.tr(
      kind == 'privacy'
          ? 'privacy_policy'
          : kind == 'terms'
              ? 'terms'
              : 'about_app',
    );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: kind == 'about'
            ? const _AboutBody()
            : _DocBody(kind: kind, title: title),
      ),
    );
  }
}

// ------------------------------------------------------------ Privacy / Terms
class _DocBody extends StatelessWidget {
  const _DocBody({required this.kind, required this.title});
  final String kind;
  final String title;

  @override
  Widget build(BuildContext context) {
    final doc = legalDoc(kind, context.isBn);
    final bodyStyle = TextStyle(
      fontSize: 14.5,
      height: 1.7,
      color: context.cs.onSurface.withOpacity(0.85),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        // header card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: AppColors.brandGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  kind == 'privacy'
                      ? Icons.privacy_tip_outlined
                      : Icons.description_outlined,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${context.tr('legal_updated')}: ${doc.lastUpdated}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(doc.intro, style: bodyStyle),
        for (var i = 0; i < doc.sections.length; i++)
          _SectionView(
            number: context.digits(i + 1),
            section: doc.sections[i],
            bodyStyle: bodyStyle,
          ),
        const SizedBox(height: 24),
        Divider(color: context.hairline),
        const SizedBox(height: 12),
        Center(
          child: Text(
            '© ${context.digits(DateTime.now().year)} Readora',
            style: TextStyle(color: context.muted, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({
    required this.number,
    required this.section,
    required this.bodyStyle,
  });
  final String number;
  final LegalSection section;
  final TextStyle bodyStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$number. ${section.title}',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: context.cs.primary,
            ),
          ),
          const SizedBox(height: 8),
          for (final p in section.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(p, style: bodyStyle),
            ),
          for (final b in section.bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 10, right: 10),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: context.cs.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(child: Text(b, style: bodyStyle)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------- About
class _AboutBody extends StatelessWidget {
  const _AboutBody();

  static const _icons = [
    Icons.explore_outlined,
    Icons.menu_book_outlined,
    Icons.bookmark_border,
    Icons.workspace_premium_outlined,
    Icons.local_fire_department_outlined,
    Icons.translate,
  ];

  @override
  Widget build(BuildContext context) {
    final t = aboutTexts(context.isBn);
    final bodyStyle = TextStyle(
      fontSize: 14.5,
      height: 1.7,
      color: context.cs.onSurface.withOpacity(0.85),
    );

    Widget heading(String s) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            s,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: context.cs.primary,
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Center(
          child: Column(
            children: [
              SizedBox(
                height: 120,
                child: Lottie.asset(AppAssets.logoAnimation),
              ),
              const SizedBox(height: 6),
              Text(
                'Readora',
                style: GoogleFonts.acme(
                  fontSize: 34,
                  color: const Color(0xFF763A7A),
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.tagline,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted, fontSize: 14),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: context.cs.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${context.tr('version')} ${context.digits(kAppVersion)}',
                  style: TextStyle(
                    color: context.cs.primary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        heading(t.storyTitle),
        Text(t.story, style: bodyStyle),
        const SizedBox(height: 26),
        heading(t.featuresTitle),
        for (var i = 0; i < t.features.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: context.cs.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_icons[i % _icons.length],
                      color: context.cs.primary, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.features[i][0],
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.features[i][1],
                        style: TextStyle(
                            fontSize: 13.5, height: 1.5, color: context.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        heading(t.commitTitle),
        Text(t.commit, style: bodyStyle),
        const SizedBox(height: 26),
        heading(context.tr('legal')),
        _LinkCard(
          icon: Icons.description_outlined,
          label: context.tr('terms'),
          kind: 'terms',
        ),
        _LinkCard(
          icon: Icons.privacy_tip_outlined,
          label: context.tr('privacy_policy'),
          kind: 'privacy',
        ),
        Card(
          elevation: 0,
          margin: const EdgeInsets.only(top: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: context.hairline),
          ),
          child: ListTile(
            leading: Icon(Icons.mail_outline, color: context.cs.primary),
            title: Text(context.tr('legal_contact')),
            subtitle: const Text(kSupportEmail),
          ),
        ),
        const SizedBox(height: 28),
        Center(
          child: Text(
            '© ${context.digits(DateTime.now().year)} Readora',
            style: TextStyle(color: context.muted, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.icon, required this.label, required this.kind});
  final IconData icon;
  final String label;
  final String kind;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: context.hairline),
      ),
      child: ListTile(
        leading: Icon(icon, color: context.cs.primary),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => LegalPage(kind: kind)),
        ),
      ),
    );
  }
}
