import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('landing shell exposes honest crawler metadata without hidden content',
      () async {
    final String html = await File('web/index.html').readAsString();

    expect(html, contains('name="description"'));
    expect(html, contains('name="robots"'));
    expect(html, contains('property="og:url"'));
    expect(html, contains('name="twitter:description"'));
    expect(html, contains('"@type": "WebApplication"'));
    expect(html, contains('<noscript>'));
    expect(html, contains('CV View Insights'));
    expect(html, contains('seo_bootstrap.js'));
    expect(html.toLowerCase(), isNot(contains('display:none')));
    expect(html.toLowerCase(), isNot(contains('visibility:hidden')));
  });

  test('crawler files index the product, blog and synthetic demo', () async {
    final String robots = await File('web/robots.txt').readAsString();
    final String sitemap = await File('web/sitemap.xml').readAsString();
    final String llms = await File('web/llms.txt').readAsString();
    final String bootstrap = await File('web/seo_bootstrap.js').readAsString();
    final String headers = await File('web/_headers').readAsString();

    expect(robots, contains('Allow: /u/demo'));
    expect(robots, contains('Allow: /demo/insights'));
    expect(robots, contains('Disallow: /profile'));
    expect(robots, contains('Disallow: /u/'));
    expect(robots, contains('Disallow: /r/'));
    expect(robots, contains('https://cvhere.me/sitemap.xml'));
    expect(sitemap, contains('<loc>https://cvhere.me/</loc>'));
    expect(sitemap, contains('<loc>https://cvhere.me/blog</loc>'));
    expect(sitemap, contains('<loc>https://cvhere.me/u/demo</loc>'));
    expect(
      sitemap,
      contains('<loc>https://cvhere.me/demo/insights</loc>'),
    );
    expect(sitemap, isNot(contains('/profile')));
    expect(llms, contains('does not claim to identify an anonymous visitor'));
    expect(llms, contains('Blog: https://cvhere.me/blog'));
    expect(
      llms,
      contains('Owner Insights demo: https://cvhere.me/demo/insights'),
    );
    expect(llms, isNot(contains('github.com')));
    expect(bootstrap, contains("normalizedPath === '/blog'"));
    expect(bootstrap, contains('Did they open my CV?'));
    expect(bootstrap, contains('noindex, nofollow, noarchive'));
    expect(headers, contains('/u/*'));
    expect(headers, contains('/r/*'));
    expect(headers, contains('X-Robots-Tag: noindex, nofollow, noarchive'));
  });
}
