import { expect, test } from 'claude-code/testing'

import { split } from '../hooks/register'

const ROW = { plugin: 'label-colors', surface: 'terminal', component: 'AssistantMessage' } as const

test('split: labelled paragraphs, not list items or fences', async () => {
  expect(
    split(
      'Intro.\n\n**Next:** run `nrs`\nstill next\n\n- **Inline:** no\n\n```\n**Fake:** no\n```\n\nEnd.',
    ),
  ).toEqual([
    { text: 'Intro.' },
    { label: 'Next:', text: 'run `nrs`\nstill next' },
    { text: '- **Inline:** no\n\n```\n**Fake:** no\n```\n\nEnd.' },
  ])
  expect(split('No labels here.\n\n**Bold** but no colon.')).toEqual([
    { text: 'No labels here.\n\n**Bold** but no colon.' },
  ])
})

test('a labelled block draws the label in the accent; others are the engine\'s', async $ => {
  const labelled = await $.ui.mount({ ...ROW, props: { text: '**Next:** run it', isFirstOfReply: true } })
  const label = await labelled.find({ type: 'Text', text: 'Next: ' })
  expect(label?.props.color).toBe('claude')
  await labelled.unmount()

  const plain = await $.ui.mount({ ...ROW, props: { text: 'Just text.', isFirstOfReply: true } })
  expect(await plain.find({ type: 'Text', text: /Just text/ })).toBeUndefined()
  await plain.unmount()
})
