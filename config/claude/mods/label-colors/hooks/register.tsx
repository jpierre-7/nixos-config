import type { Color, Register } from 'claude-code'

// A paragraph that opens with a bold label ending in a colon, as the global
// CLAUDE.md asks Claude to write them: "**Next:** run the tests".
const LABEL = /^\*\*([^*\n]{1,40}:)\*\*[ \t]*/
// A title on its own line: a whole line in bold ("**Funding bot**") or a
// markdown heading. Its paragraph is drawn under it, not beside it.
const TITLE = /^(?:\*\*([^*\n]{1,80})\*\*|#{1,6}[ \t]+(.+?))[ \t]*$/
const FENCE = /^\s*(```|~~~)/

// What a title says picks its color; the first row that matches wins, so the
// urgent words come first. Theme keys follow Claude Code's theme; `yellow` and
// `green` are the terminal's own (WezTerm's Noctalia palette), because
// Noctalia's theme paints Claude's `warning` key purple and its `success` key
// cyan, too close to `suggestion`. The fallback is `magenta`, because the
// `claude` accent is the same green as ANSI green.
const PALETTE: [RegExp, Color][] = [
  [/\b(urgent|blocked|blocker|broken|breaking|fail(s|ed|ing|ure)?|risk|danger|warning|don'?t)\b/i, 'error'],
  [/\b(test(s|ing)?|todo|to do|pending|waiting|not checked|unchecked|verify|questions?|unknown)\b/i, 'yellow'],
  [/\b(done|fixed|works|working|shipped|merged|passed|passing|changed|added|created|opened|updated)\b/i, 'green'],
  [/\b(note|why|cause|context|tip|fyi|separately)\b/i, 'suggestion'],
  [/\b(skipped|later|parked|deferred|not doing)\b/i, 'inactive'],
]
export const colorFor = (label: string): Color =>
  PALETTE.find(([re]) => re.test(label))?.[1] ?? 'magenta'

export type Part = { label?: string; title?: boolean; text: string }

// Splits a block's markdown into runs of plain paragraphs, labelled ones and
// titled ones. Lines inside a code fence never start a label or a title.
export const split = (text: string): Part[] => {
  const parts: Part[] = []
  let plain: string[] = []
  let inFence = false
  let isParagraphStart = true
  const flush = () => {
    if (plain.join('').trim() !== '') parts.push({ text: plain.join('\n').trim() })
    plain = []
  }
  const lines = text.split('\n')
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i]
    const label = !inFence && isParagraphStart ? LABEL.exec(line) : null
    const title = !inFence && isParagraphStart && !label ? TITLE.exec(line) : null
    if (label || title) {
      flush()
      // The paragraph runs to the next blank line.
      const body = label ? [line.slice(label[0].length)] : []
      while (i + 1 < lines.length && lines[i + 1].trim() !== '') body.push(lines[++i])
      const text = body.join('\n').trim()
      parts.push(label ? { label: label[1], text } : { label: (title![1] ?? title![2]).trim(), title: true, text })
      isParagraphStart = true
      continue
    }
    if (FENCE.test(line)) inFence = !inFence
    plain.push(line)
    isParagraphStart = !inFence && line.trim() === ''
  }
  flush()
  return parts
}

export const register: Register = on => {
  on('ui.render', { component: 'AssistantMessage' }, async ($, e, next) => {
    // The tree below copies the terminal's bullet and gutter, and a summary row
    // would lose its " · summary" mark, so both keep the engine's own drawing.
    if (e.surface !== 'terminal' || e.props.isSummary) return next(e)
    const parts = split(e.props.text)
    if (!parts.some(p => p.label !== undefined)) return next(e)

    const { Box, Text, Markdown } = $.ui.resolve(e)
    return (
      <Box flexDirection="row">
        <Box width={2} flexShrink={0}>
          <Text>{e.props.isFirstOfReply ? '●' : ' '}</Text>
        </Box>
        <Box flexDirection="column" flexGrow={1} rowGap={1}>
          {parts.map(p =>
            p.label === undefined ? (
              <Markdown text={p.text} />
            ) : p.title ? (
              <Box flexDirection="column">
                <Text color={colorFor(p.label)} weight="bold">{p.label}</Text>
                {p.text !== '' && <Markdown text={p.text} />}
              </Box>
            ) : (
              <Box flexDirection="row">
                <Text color={colorFor(p.label)} weight="bold">{`${p.label} `}</Text>
                <Box flexGrow={1} flexShrink={1}>
                  <Markdown text={p.text} />
                </Box>
              </Box>
            ),
          )}
        </Box>
      </Box>
    )
  })
}
