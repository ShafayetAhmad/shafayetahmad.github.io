---
layout: profile
title: Sitemap
permalink: /sitemap/
---

- [Home]({{ '/' | relative_url }})
{% for item in site.data.navigation.pages %}- [{{ item.title }}]({{ item.url | relative_url }})
{% endfor %}
[XML sitemap]({{ '/sitemap.xml' | relative_url }}).
