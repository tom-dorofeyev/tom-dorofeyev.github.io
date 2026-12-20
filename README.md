# Tom Dorofeyev’s Blog

This is the source for my personal blog, built with [Jekyll](https://jekyllrb.com/) and hosted on [GitHub Pages](https://pages.github.com/).

👉 Live site: [https://tom-dorofeyev.github.io](https://tom-dorofeyev.github.io)  

---

## Writing workflow

- Posts live in the `_posts/` folder.  
- File naming convention: `YYYY-MM-DD-title.md`  
- Each post begins with YAML front matter, e.g.:

```yaml
---
layout: post
title: "Post Name"
date: 2025-09-07
---
```

For Hebrew and Russian editions, add Markdown files in `_translations/he/`
and `_translations/ru/`. Name each file after the English post's slug
(the filename without the date or extension). Include `layout: post`,
a translated `title`, the edition's `lang` (`he` or `ru`), and
`post_slug` matching the English slug. The layout uses the original
publication date and links the available editions automatically.

## Branch names

Use an intent prefix and a short description, such as
`feature/article-search` or `fix/hebrew-navigation`. Generate a name from
the repository root with the [branch-naming script](.agents/skills/branch-naming/scripts/branch-name.sh).

```sh
.agents/skills/branch-naming/scripts/branch-name.sh feature "Article search"
```
