import { expect, test } from 'claude-code/testing'

import { colorFor, split } from '../hooks/register'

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

test('split: a bold line or a heading is a title over its paragraph', async () => {
  expect(
    split('**Funding bot**\n- Its 3 CI checks\n\n## Waiting on others\n\nText.\n\n- **List** item\n\n```\n**Fake**\n```'),
  ).toEqual([
    { label: 'Funding bot', title: true, text: '- Its 3 CI checks' },
    { label: 'Waiting on others', title: true, text: '' },
    { text: 'Text.\n\n- **List** item\n\n```\n**Fake**\n```' },
  ])
})

test('colorFor: the words in a title pick its color', async () => {
  expect(colorFor('Urgent')).toBe('error')
  expect(colorFor('Need to test')).toBe('yellow')
  expect(colorFor('Not checked:')).toBe('yellow')
  expect(colorFor('Done:')).toBe('green')
  expect(colorFor('Changed:')).toBe('green')
  expect(colorFor('Cause:')).toBe('suggestion')
  expect(colorFor('Skipped:')).toBe('inactive')
  expect(colorFor('Funding bot')).toBe('magenta')
  expect(colorFor('Next:')).toBe('magenta')
})

test('a labelled block draws the label in its color; others are the engine\'s', async $ => {
  const labelled = await $.ui.mount({ ...ROW, props: { text: '**Next:** run it', isFirstOfReply: true } })
  const label = await labelled.find({ type: 'Text', text: 'Next: ' })
  expect(label?.props.color).toBe('magenta')
  await labelled.unmount()

  const titled = await $.ui.mount({ ...ROW, props: { text: '**Urgent**\n- fix it', isFirstOfReply: true } })
  const title = await titled.find({ type: 'Text', text: 'Urgent' })
  expect(title?.props.color).toBe('error')
  await titled.unmount()

  const plain = await $.ui.mount({ ...ROW, props: { text: 'Just text.', isFirstOfReply: true } })
  expect(await plain.find({ type: 'Text', text: /Just text/ })).toBeUndefined()
  await plain.unmount()
})
