import React from 'react';
import { Composition, registerRoot } from 'remotion';
import { FrostworksTitle, FrostworksJudging, FrostworksTrailer, judgingDuration, orderedRows, awardRecipient } from './components';
function Root() {
  return <>
  <Composition id="FrostworksTitle" component={FrostworksTitle} durationInFrames={240} fps={30} width={1920} height={1080} />
  <Composition id="FrostworksJudging" component={FrostworksJudging} fps={30} width={1920} height={1080} durationInFrames={judgingDuration(4, 30, true)} calculateMetadata={({
      props
    }) => ({
      durationInFrames: judgingDuration(orderedRows(props.contestants).length, 30, !!awardRecipient(props.contestants))
    })} defaultProps={{
      schema_version: 1,
      contestants: [{
        rank: 1,
        name: 'QA 1',
        total: 95,
        scores: {
          Size: 29,
          Shape: 19,
          Design: 14,
          Balance: 14,
          Finish: 19
        },
        feedback: 'Coordinated accessories, strong balance and a complete face.',
        source: 'Staged fixture · offline rubric'
      }, {
        rank: 2,
        name: 'QA 2',
        total: 88,
        scores: {
          Size: 26,
          Shape: 17,
          Design: 13,
          Balance: 14,
          Finish: 18
        },
        feedback: 'A cohesive design with room to grow the base.',
        award: 'Best in Show',
        award_reason: 'A playful design with a distinctive silhouette and cohesive accessories.',
        source: 'Staged fixture · offline rubric'
      }, {
        rank: 3,
        name: 'QA 3',
        total: 77,
        scores: {
          Size: 22,
          Shape: 15,
          Design: 11,
          Balance: 12,
          Finish: 17
        },
        feedback: 'A complete form; a steadier stack could lift the score.',
        source: 'Staged fixture · offline rubric'
      }, {
        rank: 4,
        name: 'QA 4',
        total: 65,
        scores: {
          Size: 21,
          Shape: 12,
          Design: 9,
          Balance: 10,
          Finish: 13
        },
        feedback: 'The silhouette needs stronger proportions and more finishing touches.',
        source: 'Staged fixture · offline rubric'
      }]
    }} />
  <Composition id="FrostworksTrailer" component={FrostworksTrailer} durationInFrames={675} fps={30} width={1920} height={1080} defaultProps={{
      rollingFolder: 'captures/rolling',
      rollingFrames: 96,
      rollingFps: 30,
      finaleFolder: 'captures/finale',
      finaleFrames: 132,
      finaleFps: 30,
      finalePrefix: 'finale-',
      finaleOffset: 30
    }} />
</>;
}
registerRoot(Root);
