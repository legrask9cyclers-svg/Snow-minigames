import React from 'react';
import { AbsoluteFill, Easing, Img, Interactive, Sequence, interpolate, staticFile, useCurrentFrame, useVideoConfig } from 'remotion';
import { Audio } from '@remotion/media';
const ice = '#b8ecf9',
  gold = '#f1cd7d',
  white = '#f5fcff',
  muted = '#9eb8c8';
const sans = 'Bahnschrift, Segoe UI, Arial, sans-serif';
const clamp = {
  extrapolateLeft: 'clamp',
  extrapolateRight: 'clamp'
};
const ease = {
  ...clamp,
  easing: Easing.bezier(.16, 1, .3, 1)
};
const categories = [['Size', 30], ['Shape', 20], ['Design', 15], ['Balance', 15], ['Finish', 20]];
const flakes = Array.from({
  length: 64
}, (_, i) => ({
  x: (i * 137.508 + 40) % 1920,
  y: (i * 77.23 + 100) % 1080,
  r: 1.5 + i % 5 * .7,
  s: .7 + i % 7 * .23,
  a: .1 + i % 5 * .055
}));
function Snowfall({
  warm = false
}) {
  const frame = useCurrentFrame();
  return <AbsoluteFill style={{
    pointerEvents: 'none',
    overflow: 'hidden'
  }}>{flakes.map((p, i) => <div key={i} style={{
      position: 'absolute',
      left: (p.x + frame * (.4 + i % 3 * .1)) % 1940 - 20,
      top: (p.y + frame * p.s) % 1100 - 10,
      width: p.r * 2,
      height: p.r * 2,
      borderRadius: '50%',
      opacity: p.a,
      backgroundColor: warm && i % 3 === 0 ? gold : ice,
      boxShadow: '0 0 10px #b8ecf95c'
    }} />)}</AbsoluteFill>;
}
function Backdrop({
  winner = false
}) {
  return <AbsoluteFill style={{
    background: winner ? 'radial-gradient(ellipse at 53% 45%,#3e493c 0%,#112b37 45%,#07131f 90%)' : 'radial-gradient(ellipse at 62% 29%,#224d60 0%,#0e3042 45%,#06131f 95%)',
    fontFamily: sans,
    color: white
  }}>
    <div style={{
      position: 'absolute',
      inset: 0,
      opacity: .12,
      background: 'repeating-linear-gradient(155deg,transparent 0 97px,#b8ecf9 99px,transparent 101px 260px)'
    }} />
    <div style={{
      position: 'absolute',
      left: 0,
      right: 0,
      bottom: 0,
      height: 300,
      background: 'linear-gradient(0deg,#0b1e2d,#285869)',
      opacity: .38,
      clipPath: 'polygon(0 65%,16% 56%,28% 66%,44% 25%,62% 59%,76% 42%,100% 70%,100% 100%,0 100%)'
    }} />
    <div style={{
      position: 'absolute',
      inset: 40,
      border: '1px solid #b8ecf926',
      borderRadius: 6
    }} /><Snowfall warm={winner} />
  </AbsoluteFill>;
}
function FrostEmblem({
  size = 150,
  color = ice
}) {
  return <div style={{
    position: 'relative',
    width: size,
    height: size,
    flexShrink: 0
  }}>
    {[0, 60, 120].map(a => <div key={a} style={{
      position: 'absolute',
      left: '50%',
      top: '50%',
      width: size * .74,
      height: 5,
      background: color,
      borderRadius: 5,
      translate: '-50% -50%',
      rotate: `${a}deg`,
      boxShadow: `0 0 14px ${color}80`
    }}>
      {[-1, 1].map(side => <React.Fragment key={side}><div style={{
          position: 'absolute',
          [side < 0 ? 'left' : 'right']: size * .105,
          top: -size * .06,
          width: size * .16,
          height: 3,
          background: color,
          rotate: `${side * 39}deg`,
          transformOrigin: side < 0 ? 'left' : 'right'
        }} />
        <div style={{
          position: 'absolute',
          [side < 0 ? 'left' : 'right']: size * .105,
          top: size * .06,
          width: size * .16,
          height: 3,
          background: color,
          rotate: `${side * -39}deg`,
          transformOrigin: side < 0 ? 'left' : 'right'
        }} /></React.Fragment>)}
    </div>)}
    <div style={{
      position: 'absolute',
      inset: size * .06,
      border: `2px solid ${color}7a`,
      borderRadius: '50%'
    }} />
    <div style={{
      position: 'absolute',
      inset: 0,
      border: `1px solid ${color}33`,
      borderRadius: '50%'
    }} />
  </div>;
}
function Wordmark({
  subtitle = 'SNOWMAN CHALLENGE',
  compact = false
}) {
  const f = useCurrentFrame();
  const {
    fps
  } = useVideoConfig();
  return <AbsoluteFill style={{
    justifyContent: 'center',
    alignItems: 'center',
    gap: 22,
    opacity: interpolate(f, [0, .35 * fps], [0, 1], ease),
    translate: `0 ${interpolate(f, [0, .6 * fps], [26, 0], ease)}px`
  }}>
    <div style={{
      scale: interpolate(f, [0, .75 * fps], [.86, 1], ease)
    }}><FrostEmblem size={142} /></div>
    <Interactive.Div name="Frostworks wordmark" style={{
      fontFamily: sans,
      fontSize: compact ? 130 : 152,
      fontWeight: 800,
      letterSpacing: 12,
      color: white,
      lineHeight: 1,
      marginTop: 14,
      textShadow: '0 8px 50px #051320, 0 0 25px #b8ecf94d'
    }}>FROSTWORKS</Interactive.Div>
    <div style={{
      width: 670,
      height: 2,
      background: 'linear-gradient(90deg,transparent,#f1cd7d,transparent)'
    }} />
    <Interactive.Div name="Subtitle" style={{
      fontSize: 31,
      fontWeight: 600,
      letterSpacing: 10,
      color: gold
    }}>{subtitle}</Interactive.Div>
  </AbsoluteFill>;
}
function CountdownBeat({
  number
}) {
  const f = useCurrentFrame();
  const {
    fps
  } = useVideoConfig();
  return <AbsoluteFill style={{
    justifyContent: 'center',
    alignItems: 'center'
  }}>
    <div style={{
      position: 'absolute',
      top: 115,
      fontSize: 28,
      fontWeight: 600,
      letterSpacing: 8,
      color: ice
    }}>GET READY</div>
    <div style={{
      position: 'absolute',
      width: 400,
      height: 400,
      border: '3px solid #b8ecf980',
      borderRadius: '50%',
      scale: interpolate(f, [0, .5 * fps], [.77, 1.32], ease),
      opacity: interpolate(f, [0, .6 * fps], [1, 0], clamp)
    }} />
    <div style={{
      position: 'absolute',
      width: 370,
      height: 370,
      border: '1px solid #b8ecf936',
      borderRadius: '50%',
      boxShadow: 'inset 0 0 90px #a4ddf51a,0 0 80px #a4ddf51a'
    }} />
    <Interactive.Div name={`Countdown ${number}`} style={{
      fontSize: 270,
      fontWeight: 800,
      color: white,
      lineHeight: 1,
      scale: interpolate(f, [0, .3 * fps], [1.36, 1], ease),
      opacity: interpolate(f, [0, .15 * fps], [0, 1], clamp),
      textShadow: '0 0 80px #b8ecf985,0 8px 44px #071520'
    }}>{number}</Interactive.Div>
    <div style={{
      position: 'absolute',
      bottom: 140,
      color: muted,
      fontSize: 24,
      letterSpacing: 5
    }}>82 SECONDS TO BUILD</div>
    <Audio src={staticFile('audio/countdown.wav')} volume={.77} />
  </AbsoluteFill>;
}
function GoBeat() {
  const f = useCurrentFrame();
  const {
    fps
  } = useVideoConfig();
  return <AbsoluteFill style={{
    alignItems: 'center',
    justifyContent: 'center',
    gap: 38
  }}>
    <div style={{
      position: 'absolute',
      width: 720,
      height: 720,
      borderRadius: '50%',
      background: 'radial-gradient(circle,#b8ecf92b,transparent 70%)',
      scale: interpolate(f, [0, .5 * fps], [.65, 1.45], ease),
      opacity: interpolate(f, [0, .7 * fps], [1, 0], clamp)
    }} />
    <Interactive.Div name="Round start" style={{
      fontSize: 206,
      fontWeight: 800,
      letterSpacing: 5,
      lineHeight: 1,
      color: gold,
      scale: interpolate(f, [0, .18 * fps, .42 * fps], [.7, 1.09, 1], ease),
      textShadow: '0 10px 48px #0009'
    }}>ROLL!</Interactive.Div>
    <Interactive.Div name="Build prompt" style={{
      fontSize: 38,
      letterSpacing: 7,
      fontWeight: 600,
      color: white
    }}>ROLL · SHAPE · DECORATE</Interactive.Div>
    <Audio src={staticFile('audio/go.wav')} volume={.8} />
  </AbsoluteFill>;
}
export function FrostworksTitle() {
  const {
    fps
  } = useVideoConfig();
  return <AbsoluteFill><Backdrop /><Audio src={staticFile('audio/winter-bed.wav')} volume={.57} />
  <Sequence name="Title" durationInFrames={2.2 * fps}><Wordmark /></Sequence>
  <Sequence name="3" from={2.2 * fps} durationInFrames={1.1 * fps}><CountdownBeat number="3" /></Sequence>
  <Sequence name="2" from={3.3 * fps} durationInFrames={1.1 * fps}><CountdownBeat number="2" /></Sequence>
  <Sequence name="1" from={4.4 * fps} durationInFrames={1.1 * fps}><CountdownBeat number="1" /></Sequence>
  <Sequence name="Go" from={5.5 * fps} durationInFrames={2.5 * fps}><GoBeat /></Sequence></AbsoluteFill>;
}
const points = [[0, 0], [350, 0], [640, 0], [1050, 0], [1530, 0], [1920, 0], [1920, 320], [1920, 780], [1920, 1080], [1460, 1080], [1000, 1080], [540, 1080], [0, 1080], [0, 560], [0, 240]].map(([x, y]) => ({
  x,
  y,
  a: Math.atan2(y - 540, x - 960),
  l: Math.hypot(x - 960, y - 540)
}));
function IceCrack() {
  const f = useCurrentFrame();
  const {
    fps
  } = useVideoConfig();
  const drift = interpolate(f, [.14 * fps, .56 * fps], [0, 1], ease);
  const opacity = interpolate(f, [0, .11 * fps, .41 * fps, .67 * fps], [0, .76, .82, 0], clamp);
  return <AbsoluteFill style={{
    pointerEvents: 'none',
    overflow: 'hidden'
  }}>
    <div style={{
      position: 'absolute',
      inset: 0,
      background: 'radial-gradient(circle,#e7fcff,#a4deff88 34%,transparent 76%)',
      opacity: interpolate(f, [0, .05 * fps, .2 * fps], [0, .44, 0], clamp)
    }} />
    {points.map((p, i) => {
      const n = points[(i + 1) % points.length];
      return <div key={i} style={{
        position: 'absolute',
        inset: 0,
        clipPath: `polygon(960px 540px,${p.x}px ${p.y}px,${n.x}px ${n.y}px)`,
        background: `linear-gradient(${i * 37}deg,#367c9f,#ddfaff 45%,#a4dfef 70%,#538eaa)`,
        opacity,
        translate: `${Math.cos(p.a) * 180 * drift}px ${Math.sin(p.a) * 180 * drift + 90 * drift}px`,
        rotate: `${(i % 2 ? 1 : -1) * 5 * drift}deg`
      }} />;
    })}
    {points.map((p, i) => <div key={`line-${i}`} style={{
      position: 'absolute',
      left: 960,
      top: 540,
      width: p.l,
      height: i % 3 === 0 ? 5 : 2,
      transformOrigin: '0 50%',
      rotate: `${p.a}rad`,
      background: '#f3ffff',
      boxShadow: '0 0 8px #58c8ff',
      opacity: interpolate(f, [0, .12 * fps, .38 * fps], [0, .96, 0], clamp),
      scale: `${interpolate(f, [0, .16 * fps], [0, 1], ease)} 1`
    }} />)}
    <Audio src={staticFile('audio/ice-crack.wav')} volume={.64} />
  </AbsoluteFill>;
}
function RevealIntro({
  count,
  fixture
}) {
  const f = useCurrentFrame();
  const {
    fps
  } = useVideoConfig();
  return <AbsoluteFill><Backdrop />
  <div style={{
      position: 'absolute',
      left: 118,
      top: 112,
      display: 'flex',
      gap: 26,
      alignItems: 'center'
    }}><FrostEmblem size={66} /><span style={{
        fontWeight: 700,
        fontSize: 31,
        letterSpacing: 6,
        color: ice
      }}>FROSTWORKS</span></div>
  <div style={{
      position: 'absolute',
      inset: 0,
      display: 'flex',
      flexDirection: 'column',
      alignItems: 'center',
      justifyContent: 'center',
      gap: 28,
      opacity: interpolate(f, [0, .35 * fps], [0, 1], ease),
      translate: `0 ${interpolate(f, [0, .35 * fps], [32, 0], ease)}px`
    }}>
    <Interactive.Div name="Judging intro" style={{
        fontSize: 122,
        fontWeight: 800,
        letterSpacing: 5,
        color: white
      }}>THE FINAL REVEAL</Interactive.Div>
    <div style={{
        width: 365,
        height: 2,
        background: gold
      }} /><div style={{
        fontSize: 32,
        fontWeight: 500,
        letterSpacing: 4,
        color: gold
      }}>{count} CONTESTANTS · LOWEST RANK FIRST</div>
  </div>{fixture && <div style={{
      position: 'absolute',
      bottom: 125,
      width: '100%',
      textAlign: 'center',
      fontSize: 24,
      letterSpacing: 5,
      color: muted
    }}>STAGED SCORE DEMO</div>}</AbsoluteFill>;
}
function CategoryBar({
  label,
  score,
  max,
  index,
  winner
}) {
  const f = useCurrentFrame();
  const {
    fps
  } = useVideoConfig();
  const p = interpolate(f, [.22 * fps + index * 2, .75 * fps + index * 2], [0, 1], ease);
  return <div style={{
    height: 95,
    display: 'flex',
    flexDirection: 'column',
    justifyContent: 'center',
    gap: 10
  }}>
  <div style={{
      display: 'flex',
      justifyContent: 'space-between',
      alignItems: 'center'
    }}><div style={{
        fontSize: 30,
        fontWeight: 600,
        color: white
      }}>{label}</div><div style={{
        fontSize: 35,
        fontWeight: 700,
        fontVariantNumeric: 'tabular-nums',
        color: winner ? gold : ice
      }}>{Math.round(score * p)} <span style={{
          fontSize: 24,
          color: muted
        }}>/ {max}</span></div></div>
  <div style={{
      height: 13,
      background: '#a1ccdf27',
      borderRadius: 7,
      overflow: 'hidden'
    }}><div style={{
        width: `${Math.max(0, Math.min(1, score / max)) * p * 100}%`,
        height: '100%',
        borderRadius: 7,
        background: winner ? 'linear-gradient(90deg,#b58b47,#f5dc9d)' : 'linear-gradient(90deg,#428ba7,#b8ecf9)',
        boxShadow: '0 0 14px #b8ecf970'
      }} /></div></div>;
}
function RevealCard({
  row,
  fixture
}) {
  const f = useCurrentFrame();
  const {
    fps,
    durationInFrames
  } = useVideoConfig();
  const winner = row.rank === 1;
  const appear = interpolate(f, [0, .35 * fps], [0, 1], ease);
  const number = interpolate(f, [.25 * fps, .85 * fps], [0, row.total], ease);
  return <AbsoluteFill><Backdrop winner={winner} />
  <div style={{
      position: 'absolute',
      top: 88,
      left: 110,
      right: 110,
      display: 'flex',
      justifyContent: 'space-between',
      alignItems: 'center'
    }}><div style={{
        display: 'flex',
        gap: 25,
        alignItems: 'center'
      }}><FrostEmblem size={65} color={winner ? gold : ice} /><div style={{
          fontSize: 28,
          fontWeight: 700,
          letterSpacing: 6,
          color: ice
        }}>FROSTWORKS</div></div><div style={{
        fontSize: 23,
        color: fixture ? gold : muted,
        letterSpacing: 4
      }}>{fixture ? 'STAGED SCORE DEMO' : 'MATCH RESULTS'}</div></div>
  <div style={{
      position: 'absolute',
      left: 110,
      top: 230,
      width: 690,
      height: 700,
      opacity: appear,
      translate: `${interpolate(f, [0, .4 * fps], [-56, 0], ease)}px 0`,
      display: 'flex',
      flexDirection: 'column',
      justifyContent: 'center',
      alignItems: 'flex-start'
    }}>
    <div style={{
        fontSize: winner ? 53 : 38,
        fontWeight: 700,
        letterSpacing: 6,
        color: winner ? gold : ice,
        lineHeight: 1
      }}>{winner ? 'WINNER' : `RANK ${String(row.rank).padStart(2, '0')}`}</div>
    <div style={{
        fontSize: Math.max(48, Math.min(112, 1150 / Math.max(8, String(row.name).length))),
        lineHeight: 1.12,
        fontWeight: 800,
        color: white,
        marginTop: 24,
        maxWidth: 690,
        overflowWrap: 'anywhere'
      }}>{row.name}</div>
    <div style={{
        width: 515,
        height: 2,
        background: `linear-gradient(90deg,${winner ? gold : ice},transparent)`,
        marginTop: 40,
        marginBottom: 30
      }} />
    <div style={{
        display: 'flex',
        alignItems: 'baseline',
        gap: 15,
        lineHeight: 1
      }}><div style={{
          fontWeight: 800,
          fontSize: 194,
          color: winner ? gold : white,
          fontVariantNumeric: 'tabular-nums'
        }}>{Math.round(number)}</div><div style={{
          fontSize: 66,
          fontWeight: 600,
          color: muted
        }}>/ 100</div></div>
    <div style={{
        marginTop: 24,
        fontSize: 25,
        letterSpacing: 4,
        color: muted
      }}>TOTAL SCORE</div><div style={{
        marginTop: 38,
        fontSize: 25,
        fontWeight: 600,
        color: winner ? gold : ice
      }}>{row.source || 'Offline rubric'}</div>
  </div>
  <div style={{
      position: 'absolute',
      left: 860,
      right: 110,
      top: 220,
      bottom: 134,
      padding: '48px 64px 42px',
      background: 'linear-gradient(150deg,#0e283ab8,#102c3cd9)',
      border: `1px solid ${winner ? '#f1cd7d66' : '#b8ecf93c'}`,
      borderRadius: 30,
      boxShadow: '0 14px 70px #030b15aa',
      opacity: appear,
      translate: `${interpolate(f, [0, .4 * fps], [60, 0], ease)}px 0`
    }}>
    <div style={{
        fontSize: 28,
        fontWeight: 700,
        color: ice,
        letterSpacing: 6,
        paddingBottom: 20
      }}>CATEGORY SCORES</div>{categories.map(([label, max], index) => <CategoryBar key={label} label={label} score={Number(row.scores?.[label] ?? 0)} max={max} index={index} winner={winner} />)}
    {!!row.feedback && <div style={{
        marginTop: 16,
        fontSize: 24,
        lineHeight: 1.26,
        color: '#dceefa',
        maxHeight: 91,
        overflow: 'hidden'
      }}>{row.feedback}</div>}
  </div>
  {winner ? <><div style={{
        position: 'absolute',
        left: 96,
        bottom: 95,
        right: 96,
        display: 'flex',
        justifyContent: 'center',
        fontSize: 26,
        letterSpacing: 6,
        color: gold,
        fontWeight: 700
      }}>LAST SNOWMAN STANDING</div><Audio src={staticFile('audio/winner.wav')} volume={.62} /></> : <Sequence name="Ice crack transition" from={durationInFrames - Math.round(.67 * fps)} durationInFrames={Math.round(.67 * fps)}><IceCrack /></Sequence>}
</AbsoluteFill>;
}
const introSeconds = 1.5,
  rankSeconds = 2.8,
  winnerSeconds = 4.5,
  awardSeconds = 4.5;
export function orderedRows(contestants) {
  return Array.isArray(contestants) ? contestants.slice().sort((a, b) => Number(b.rank) - Number(a.rank)) : [];
}
export function judgingDuration(count, fps = 30, hasAward = false) {
  return Math.round((introSeconds + Math.max(0, count - 1) * rankSeconds + winnerSeconds + (hasAward ? awardSeconds : 0)) * fps);
}
export function awardRecipient(contestants) {
  return orderedRows(contestants).find(row => row.award === 'Best in Show');
}
function BestInShowCard({row, fixture}) {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const appear = interpolate(frame, [0, .5 * fps], [0, 1], ease);
  return <AbsoluteFill>
    <Backdrop winner />
    <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', fontFamily: sans, opacity: appear, transform: `translateY(${(1-appear)*28}px)`, textAlign: 'center', color: white, gap: 26}}>
      <FrostEmblem size={150} color={gold} />
      <div style={{fontSize: 30, fontWeight: 700, letterSpacing: 8, color: gold}}>CREATIVITY AWARD</div>
      <div style={{fontSize: 124, fontWeight: 800}}>BEST IN SHOW</div>
      <div style={{height: 2, width: 690, background: 'linear-gradient(90deg,transparent,#f1cd7d,transparent)'}} />
      <div style={{fontSize: 74, maxWidth: 1400, overflowWrap: 'anywhere', fontWeight: 700, color: gold}}>{row.name}</div>
      <div style={{fontSize: 34, maxWidth: 1150, lineHeight: 1.3, color: white}}>{row.award_reason || 'A memorable design recognized for its creativity.'}</div>
    </AbsoluteFill>
    {fixture && <div style={{position: 'absolute', bottom: 120, width: '100%', fontFamily: sans, fontSize: 24, letterSpacing: 5, textAlign: 'center', color: muted}}>STAGED SCORE DEMO</div>}
    <Audio src={staticFile('audio/winner.wav')} volume={.5} />
  </AbsoluteFill>;
}
// These repeated cards intentionally follow the exported match data rather than
// hand-authored timings, so four or twelve ranks use the same reveal.
export function FrostworksJudging({
  contestants = []
}) {
  const {
    fps
  } = useVideoConfig();
  const rows = orderedRows(contestants);
  const fixture = rows.every(r => String(r.source).startsWith('Staged fixture'));
  const award = awardRecipient(contestants);
  return <AbsoluteFill><Audio src={staticFile('audio/winter-bed.wav')} volume={.45} />
  <Sequence name="Judging introduction" durationInFrames={Math.round(introSeconds * fps)}><RevealIntro count={rows.length} fixture={fixture} /></Sequence>{rows.map((row, i) => <Sequence key={row.rank} name={`Rank ${row.rank} — ${row.name}`} from={Math.round((introSeconds + i * rankSeconds) * fps)} durationInFrames={Math.round((row.rank === 1 ? winnerSeconds : rankSeconds) * fps)}><RevealCard row={row} fixture={fixture} /></Sequence>)}
  {award && <Sequence name="Best in Show award" from={judgingDuration(rows.length, fps)} durationInFrames={Math.round(awardSeconds * fps)}><BestInShowCard row={award} fixture={fixture} /></Sequence>}</AbsoluteFill>;
}
function CapturePanel({
  shot,
  headline,
  kicker,
  caption,
  side = 'left',
  staged = false,
  frameFolder = '',
  frameCount = 0,
  sourceFps = 30,
  framePrefix = 'roll-',
  frameOffset = 0
}) {
  const f = useCurrentFrame();
  const {
    fps,
    durationInFrames
  } = useVideoConfig();
  const p = interpolate(f, [0, durationInFrames - 1], [0, 1], clamp);
  const appear = interpolate(f, [0, .3 * fps], [0, 1], ease);
  const asset = frameFolder && frameCount > 0 ? `${frameFolder}/${framePrefix}${String(Math.min(frameCount - 1, frameOffset + Math.floor(f * sourceFps / fps))).padStart(4, '0')}.jpg` : shot;
  const imageLeft = side === 'left' ? 655 : 70,
    textLeft = side === 'left' ? 105 : 1350;
  return <AbsoluteFill><Backdrop /><div style={{
      position: 'absolute',
      left: imageLeft,
      top: 170,
      width: 1190,
      height: 669,
      borderRadius: 22,
      overflow: 'hidden',
      border: `1px solid ${staged ? gold + '80' : '#b8ecf970'}`,
      boxShadow: '0 36px 85px #030d16aa'
    }}><Img name="Godot capture" src={staticFile(asset)} style={{
        width: '100%',
        height: '100%',
        objectFit: 'cover',
        scale: frameFolder ? 1 : 1 + .027 * p,
        transformOrigin: side === 'left' ? '20% 60%' : '80% 60%'
      }} /></div>
    <div style={{
      position: 'absolute',
      left: textLeft,
      top: 210,
      width: 460,
      height: 585,
      display: 'flex',
      flexDirection: 'column',
      justifyContent: 'center',
      gap: 22,
      opacity: appear,
      translate: `0 ${interpolate(f, [0, .4 * fps], [35, 0], ease)}px`
    }}><Interactive.Div name="Shot label" style={{
        fontSize: 26,
        color: staged ? gold : ice,
        fontWeight: 700,
        letterSpacing: 4
      }}>{kicker}</Interactive.Div><Interactive.Div name="Shot headline" style={{
        fontSize: 81,
        lineHeight: .99,
        fontWeight: 800,
        color: white,
        letterSpacing: -1.8
      }}>{headline}</Interactive.Div><div style={{
        width: 140,
        height: 4,
        background: gold,
        margin: '10px 0'
      }} /><Interactive.Div name="Shot caption" style={{
        fontSize: 30,
        lineHeight: 1.32,
        color: '#c9e3ee'
      }}>{caption}</Interactive.Div></div>
    <div style={{
      position: 'absolute',
      bottom: 105,
      left: 105,
      right: 105,
      display: 'flex',
      justifyContent: 'space-between',
      fontSize: 23,
      letterSpacing: 5,
      color: muted
    }}><span>FROSTWORKS · GODOT PROTOTYPE</span><span style={{
        color: staged ? gold : ice
      }}>{staged ? 'STAGED QA FINALE' : 'GAME CAPTURE'}</span></div></AbsoluteFill>;
}
function TrailerOpen() {
  return <AbsoluteFill><Backdrop /><Wordmark subtitle="GODOT 3D PROTOTYPE" compact /></AbsoluteFill>;
}
function TrailerEnd() {
  const f = useCurrentFrame();
  const {
    fps
  } = useVideoConfig();
  return <AbsoluteFill><Backdrop winner /><div style={{
      position: 'absolute',
      inset: 0,
      display: 'flex',
      flexDirection: 'column',
      alignItems: 'center',
      justifyContent: 'center',
      gap: 28,
      opacity: interpolate(f, [0, .4 * fps], [0, 1], ease)
    }}><FrostEmblem size={120} color={gold} />
  <Interactive.Div name="Closing title" style={{
        fontFamily: sans,
        fontSize: 123,
        fontWeight: 800,
        letterSpacing: 11,
        color: white,
        lineHeight: 1
      }}>FROSTWORKS</Interactive.Div><div style={{
        display: 'flex',
        gap: 35,
        marginTop: 40
      }}><div style={{
          padding: '26px 61px',
          border: '1px solid #b8ecf95c',
          borderRadius: 12,
          textAlign: 'center',
          background: '#143649aa'
        }}><div style={{
            fontSize: 59,
            color: gold,
            fontWeight: 800
          }}>4 PLAYERS</div><div style={{
            fontSize: 27,
            letterSpacing: 5,
            color: ice
          }}>QUICK MATCH</div></div><div style={{
          padding: '26px 61px',
          border: '1px solid #b8ecf95c',
          borderRadius: 12,
          textAlign: 'center',
          background: '#143649aa'
        }}><div style={{
            fontSize: 59,
            color: gold,
            fontWeight: 800
          }}>12 PLAYERS</div><div style={{
            fontSize: 27,
            letterSpacing: 5,
            color: ice
          }}>GRAND MATCH</div></div></div><Interactive.Div name="Availability" style={{
        fontSize: 25,
        letterSpacing: 3,
        color: muted,
        marginTop: 26
      }}>PRACTICE · LAN / DIRECT-IP MULTIPLAYER PROTOTYPE</Interactive.Div></div></AbsoluteFill>;
}
export function FrostworksTrailer({
  rollingFolder = '',
  rollingFrames = 0,
  rollingFps = 30,
  finaleFolder = '',
  finaleFrames = 0,
  finaleFps = 30,
  finalePrefix = 'fall-',
  finaleOffset = 0
}) {
  const {
    fps
  } = useVideoConfig();
  return <AbsoluteFill><Audio src={staticFile('audio/winter-bed.wav')} volume={.62} />
  <Sequence name="Title" durationInFrames={2.7 * fps}><TrailerOpen /></Sequence>
  <Sequence name="Roll in the yard" from={2.7 * fps} durationInFrames={3.3 * fps}><CapturePanel shot="captures/01-yard.jpg" headline="Roll. Grow. Stack." kicker="THE BUILD YARD" caption="Roll snow into three sections before the round clock runs out." frameFolder={rollingFolder} frameCount={rollingFrames} sourceFps={rollingFps} /><Sequence name="Snow crunch" from={.4 * fps} durationInFrames={.6 * fps}><Audio src={staticFile('audio/snow-crunch.ogg')} volume={.42} /></Sequence></Sequence>
  <Sequence name="Finish and decorate" from={6 * fps} durationInFrames={3.4 * fps}><CapturePanel shot="captures/02-finished-build.jpg" side="right" headline="Make it yours." kicker="SHAPE & DECORATE" caption="Choose your accessories and finish a balanced winter sculpture." /></Sequence>
  <Sequence name="Practice scoring" from={9.4 * fps} durationInFrames={3.1 * fps}><CapturePanel shot="captures/03-practice-result.jpg" headline="Five ways to score." kicker="THE JUDGING" caption="Size, shape, design, balance and finish determine the result." /></Sequence>
  <Sequence name="Staged ice finale" from={12.5 * fps} durationInFrames={3.4 * fps}><CapturePanel shot="captures/04-qa-ice-break.jpg" side="right" headline="The ice cracks." kicker="LOWEST SCORE FIRST" caption="Staged Godot QA footage demonstrates the elimination effect." staged frameFolder={finaleFolder} frameCount={finaleFrames} sourceFps={finaleFps} framePrefix={finalePrefix} frameOffset={finaleOffset} />{finaleFolder ? <Sequence name="Ice sound" from={.7 * fps} durationInFrames={.7 * fps}><Audio src={staticFile('audio/ice-crack.wav')} volume={.64} /></Sequence> : <Sequence name="Ice effect" from={2.7 * fps} durationInFrames={Math.round(.67 * fps)}><IceCrack /></Sequence>}</Sequence>
  <Sequence name="Staged winner" from={15.9 * fps} durationInFrames={3.5 * fps}><CapturePanel shot="captures/05-qa-winner.jpg" headline="Last snowman standing." kicker="THE WINNER" caption="The staged finale reveals the final sculpture still afloat." staged /><Audio src={staticFile('audio/winner.wav')} volume={.58} /></Sequence>
  <Sequence name="Match formats" from={19.4 * fps} durationInFrames={3.1 * fps}><TrailerEnd /></Sequence></AbsoluteFill>;
}
