# 🤝 Contributing

Bug reports, test results and pull requests are welcome. These rules apply to everyone except the maintainer. They keep the queue small enough for a real review.

**Submissions that skip these rules are closed without review.** You can fix them and try again.

## 📏 The basics

1. **Search first.** Add to an existing issue instead of opening a duplicate.
2. **One problem per issue. One change per pull request.**
3. **Run it yourself.** Say which Mac, which macOS version, what you ran and what it printed.
4. **Use your own words.** Keep it short. Do not paste chat output.
5. **Remove private data:** home and room names, names of people, addresses, serial numbers, Apple account details, setup codes and tokens.

## 🤖 AI tools

AI tools are allowed. Unchecked output is not.

- A person is responsible for every line and answers the review questions.
- Tick the AI box in the template if a tool wrote a large part of the work.
- Never invent logs, test results, links or hardware.
- Agents must follow [AGENTS.md](AGENTS.md).

## 🐛 Opening an issue

**Step 1. Open the issue with a template.** Keep it to a short summary. The template adds the type label. If you think another [label](https://github.com/phuanh004/homeroost/labels) fits, name it in the issue and the maintainer will add it.

**Step 2. Add one follow-up comment with the details,** in this shape:

````markdown
## Original message

> The report or request that started this, word for word, with private data removed.

## Details

What you found, and how you know.[^1]

<details>
<summary>Logs</summary>

```text
Only the lines that matter.
```

</details>

[^1]: https://link-to-the-source
````

- Quote the original message. Do not rewrite it.
- Put links in footnotes.
- Put anything longer than about 15 lines in a collapsible block.
- Link every related issue, pull request and source you used.

## 🔧 Opening a pull request

1. Open an issue first, unless it is a typo.
2. Keep the change small. Leave unrelated code alone.
3. Run `make universal`, `make test` on macOS 15, and `./scripts/check-repo.sh`.
4. If you changed `src/` or the install scripts, test on a real hub Mac. "It builds" is not a test.
5. Name commits `area: short summary`, under 72 characters. Example: `install: check SIP before copying files`.
6. Sign off every commit with `git commit -s`. This confirms the [Developer Certificate of Origin](https://developercertificate.org): you wrote the change or have the right to submit it.
7. Fill in the whole pull request template and link the issue.

## ⛔ Never submit

- Apple files, decompiled code, header dumps or text copied from Apple's documents.
- Files from `net.limneos.homekithub` or any other tweak.
- Built libraries, apps or installers.
- Real data from anyone's home.

Contributions are licensed under [Apache-2.0](LICENSE).
