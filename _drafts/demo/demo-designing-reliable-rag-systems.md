---
# DEMONSTRATION NOTE. Not research content. Never set `published: true`.
title: "Demo: Designing Reliable RAG Systems for Safety-Critical Engineering Applications"
summary: "Demonstration note showing the research-essay layout with code, a diagram, a figure with a caption, footnotes and wiki links. The text is placeholder material."
date: 2026-11-29
type: research-essay
published: false
demo: true
categories:
  - AI Systems
  - Computational Engineering
tags:
  - Retrieval-Augmented Generation
  - Fire Safety Engineering
  - AI Reliability
citation_style: author-year
references:
  - id: lewis2020
    authors: [Patrick Lewis, Ethan Perez, Aleksandra Piktus, Fabio Petroni, Vladimir Karpukhin, Naman Goyal, Heinrich Küttler, Mike Lewis, Wen-tau Yih, Tim Rocktäschel, Sebastian Riedel, Douwe Kiela]
    year: 2020
    title: "Retrieval-Augmented Generation for Knowledge-Intensive NLP Tasks"
    venue: Advances in Neural Information Processing Systems 33
    arxiv: "2005.11401"
---

> [!important] Demonstration note
> This note only demonstrates the notebook's features. None of its sentences report research findings or my views.

## Introduction

*Placeholder.* This note uses author–year citations, set with `citation_style: author-year` [@lewis2020].

## Central argument

A figure with a caption: the image sits next to the note in `assets/notes/<slug>/`, and the caption comes from the image title.

![Demonstration diagram of a pipeline: query, retrieve, generate, check sources](pipeline.svg "Figure 1. A placeholder pipeline diagram, stored next to the note.")

A Mermaid diagram, drawn in the browser:

```mermaid
flowchart LR
  Q[Question] --> R[Retrieve documents]
  R --> G[Generate answer]
  G --> C{Sources agree?}
  C -- yes --> A[Answer with citations]
  C -- no --> H[Ask a human]
```

A code block, with a copy button:

```python
def answer(question, retriever, model):
    """Placeholder pipeline for the demonstration."""
    passages = retriever.search(question, k=5)
    return model.generate(question, context=passages)
```

## Counterarguments

> [!question]- A foldable open question
> Callouts with a `-` after the type start folded. *Placeholder text.*

Footnotes work as in GitHub Markdown.[^demo]

## Links

Wiki links resolve to published notes: [[demo-human-oversight-in-ai-engineering-workflows]]. A link to a note that is not published, such as [[my private draft about something]], is shown as plain text and never becomes a link.

[^demo]: A placeholder footnote.
