import React from 'react';
import {Composition, registerRoot} from 'remotion';
import {Results,duration} from './Results';

const Root = () => <Composition id="IceAnglerJudging" component={Results} width={1920} height={1080} fps={30}
  durationInFrames={314} calculateMetadata={({props})=>({durationInFrames:duration(props)})}
  defaultProps={{schema_version:1,mode:'value',rows:[
    {demo:true,name:'Rowan',rank:1,seat:0,score:3613,fish:[
      {species:'Yellow perch',grams:400,cents:620},
      {species:'Northern pike',grams:1900,cents:1292},
      {species:'Brook trout',grams:900,cents:1701}]},
    {demo:true,name:'Fern',rank:2,seat:1,score:1890,fish:[
      {species:'Brook trout',grams:1000,cents:1890}]}
  ]}}/>;
registerRoot(Root);
