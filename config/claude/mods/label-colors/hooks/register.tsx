import type { Register } from 'claude-code'

// A paragraph that opens with a bold label ending in a colon, as the global
// CLAUDE.md asks Claude to write them: "**Next:** run the tests".
const LABEL = /^\*\*([^*\n]{1,40}:)\*\*[ \t]*/
const FENCE = /^\s*(```|~~~)/

export type Part = { label?: string; text: string }

// Splits a block's markdown into runs of plain paragraphs and labelled ones.
// Lines inside a code fence never start a label.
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
    const m = !inFence && isParagraphStart ? LABEL.exec(line) : null
    if (m) {
      flush()
      // The labelled paragraph runs to the next blank line.
      const body = [line.slice(m[0].length)]
      while (i + 1 < lines.length && lines[i + 1].trim() !== '') body.push(lines[++i])
      parts.push({ label: m[1], text: body.join('\n').trim() })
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
            ) : (
              <Box flexDirection="row">
                <Text color="claude" weight="bold">{`${p.label} `}</Text>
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
