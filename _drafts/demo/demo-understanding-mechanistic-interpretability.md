---
# DEMONSTRATION NOTE. Not research content. Never set `published: true`.
# Preview with: bundle exec jekyll serve --drafts --unpublished
title: "Demo: Understanding Mechanistic Interpretability in Large Language Models"
summary: "Demonstration note showing the paper-review layout: paper metadata, maths, callouts, citations and a table of contents. The text is placeholder material."
date: 2026-11-28
modified: 2026-11-30
type: paper-review
published: false
demo: true
featured: true
math: true
categories:
  - AI Safety and Reliability
  - Artificial Intelligence and Machine Learning
tags:
  - Mechanistic Interpretability
  - Large Language Models
paper:
  title: "Zoom In: An Introduction to Circuits"
  authors: [Chris Olah, Nick Cammarata, Ludwig Schubert, Gabriel Goh, Michael Petrov, Shan Carter]
  year: 2020
  venue: Distill
  doi: 10.23915/distill.00024.001
  url: https://distill.pub/2020/circuits/zoom-in/
references:
  - id: olah2020
    authors: [Chris Olah, Nick Cammarata, Ludwig Schubert, Gabriel Goh, Michael Petrov, Shan Carter]
    year: 2020
    title: "Zoom In: An Introduction to Circuits"
    venue: Distill
    doi: 10.23915/distill.00024.001
  - id: vaswani2017
    authors: [Ashish Vaswani, Noam Shazeer, Niki Parmar, Jakob Uszkoreit, Llion Jones, Aidan N. Gomez, Łukasz Kaiser, Illia Polosukhin]
    year: 2017
    title: "Attention Is All You Need"
    venue: Advances in Neural Information Processing Systems 30
    arxiv: "1706.03762"
related_notes:
  - demo-human-oversight-in-ai-engineering-workflows
---

> [!important] Demonstration note
> This note only demonstrates the notebook's features. None of its sentences report research findings or my views.

## Paper information

The box above the contents is filled in from the `paper` field in the front matter. Each field is optional.

## Executive summary

*Placeholder.* In a real review, this section would say in two or three sentences what the paper asks, what it does and why it matters [@olah2020].

## Background and fundamentals

Interpretability work on transformers often starts from the attention mechanism [@vaswani2017]. As an example of display maths, scaled dot-product attention is written as:

$$
\mathrm{Attention}(Q, K, V) = \mathrm{softmax}\!\left(\frac{QK^\top}{\sqrt{d_k}}\right)V \tag{1}
$$

Inline maths uses single dollars because this note sets `math: true`, for example $d_k$ or $QK^\top$.

## Key results

> [!claim]
> Statements the paper's authors make go in a `claim` callout, so readers can tell them apart from my reading of the paper. *Placeholder text.*

> [!key-finding]
> A result the paper reports would go here, with the figure or table it comes from. *Placeholder text.*

## My critical analysis

> [!interpretation] How I read the method
> My own reading of the method goes in an `interpretation` callout. *Placeholder text.*

> [!critique]
> Criticism goes in a `critique` callout. *Placeholder text.*

> [!hypothesis]
> An idea I have not tested is labelled as a hypothesis. *Placeholder text.*

## Reproducibility assessment

| Item | Available? | Notes |
| --- | --- | --- |
| Code | Placeholder | A real review would link the repository. |
| Data | Placeholder | A real review would say what is public. |
| Compute | Placeholder | A real review would note the hardware. |

## Related notes

This note links to [[demo-designing-reliable-rag-systems|the demo note on RAG systems]], which then lists this note under "Notes that link here".
