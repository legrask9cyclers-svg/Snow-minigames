import React from 'react';
import {AbsoluteFill, Sequence, interpolate, useCurrentFrame, useVideoConfig} from 'remotion';

const gold = '#f5be61', cream = '#fff3ce', foam = '#b2d8d8';
const modes = {count:'Most fish',weight:'Total weight',value:'Market value'};
const amount = (n,mode) => mode==='count' ? n+' fish' : mode==='weight' ? (n/1000).toFixed(3)+' kg' : '$'+(n/100).toFixed(2);
const beat = mode => ({count:13, weight:9, value:23})[mode];
const span = (row,mode) => 51+row.fish.length*beat(mode);
const clamp = {extrapolateLeft:'clamp',extrapolateRight:'clamp'};
export const duration = ({rows,mode}) => rows.reduce((n,r)=>n+span(r,mode),120);

function Fish({species,width=386}) {
  const hue = {'Brook trout':'#6bb1a6','Yellow perch':gold,'Northern pike':'#93b37b'}[species] || foam;
  return <svg viewBox="0 0 310 125" width={width} style={{overflow:'visible'}}>
    <path fill={hue} d="M42 60L4 18 14 60 4 106 48 74Q193 150 306 61Q246 2 166 26L111 4 120 31Q93 33 42 60Z"/>
    <path fill={cream} d="M40 68 Q182 104 306 61 Q219 143 40 68"/>
    <path fill="#e1864e" d="M122 85L97 119 162 88Z"/>
    {[0,1,2,3,4,5,6].map(i=><g key={i} transform={'translate('+(76+i*22)+' '+(49+(i%2)*9)+')'}>
      {species==='Yellow perch'?<path d="M0 -15L14 -16 5 17Z" fill="#975827"/>:<><circle r="5" fill={cream}/><circle cy="13" cx="7" r="3.4" fill="#d96838"/></>}
    </g>)}
    <path stroke="#153a42" strokeWidth="5" fill="none" d="M248 32 Q221 67 253 83M285 66 L303 61"/>
    <circle cx="267" cy="48" r="11" fill={cream}/><circle cx="269" cy="48" r="7" fill="#0b2730"/>
  </svg>;
}

function Weigh({fish,clock,step}) {
  return <div style={{position:'absolute',top:160,left:90,width:1000,height:330}}>
    <svg width="1000" height="340" viewBox="0 0 1000 340">
      <g transform={'translate(170 117) rotate('+interpolate(clock,[-14,0],[0,107],clamp)+')'}>
        <path d="M-80 0 A80 80 0 0 1 80 0" fill="none" stroke="#cf9052" strokeWidth="14"/>
        <path d="M-114 0H114L86 115H-86Z" fill="#a85c32"/>
        {[1,2,3,4,5].map(i=><path key={i} d={'M'+(-112+5*i)+' '+i*20+'h'+(224-10*i)} stroke="#e39c58" strokeWidth="9"/>)}
        <path d="M-121 0H121M-67 0L-50 116M-34 0L-25 116M0 0V116M67 0L50 116M34 0L25 116" stroke={gold} strokeWidth="9"/>
      </g>
      <path fill="#7299a2" d="M295 241H895L835 289H355Z"/><path stroke={cream} strokeWidth="12" d="M295 241H895"/>
      <rect x="394" y="285" width="402" height="34" rx="12" fill={gold}/>
    </svg>
    {fish.map((item,i)=>{
      const t=interpolate(clock,[i*step,(i+1)*step],[0,1],clamp);
      if (!t || clock>(i+16)*step) return null;
      return <div key={i} style={{position:'absolute',left:175+t*(145+(i%3)*182),top:50+t*(116-32*Math.floor(i%15/3))-62*Math.sin(t*Math.PI),rotate:(1-t)*69+'deg'}}>
        <Fish species={item.species} width={175}/>
      </div>
    })}
  </div>;
}

function Tally({row,mode,rows,index}) {
  const frame = useCurrentFrame(), step=beat(mode), clock=frame-15;
  const n=Math.max(0,Math.min(row.fish.length,Math.floor(clock/step)));
  const item=row.fish[n-1];
  const total=row.fish.slice(0,n).reduce((sum,f)=>sum+(mode==='count'?1:mode==='weight'?f.grams:f.cents),0);
  return <AbsoluteFill style={{opacity:interpolate(frame,[0,9],[0,1],clamp)}}>
    <div style={{position:'absolute',left:98,top:225,width:1170,height:735,textAlign:'center',background:'#113944',borderRadius:38}}>
      <div style={{marginTop:45,font:'bold 60px Georgia',whiteSpace:'nowrap'}}>{row.name}</div>
      {mode==='weight'?<Weigh fish={row.fish} clock={clock} step={step}/>:
       item?<div style={{position:'absolute',top:162,width:'100%'}}>
          <div style={{rotate:'-6deg',scale:interpolate(clock%step,[0,step*.25,step],[.91,1.04,1],clamp)}}><Fish species={item.species} width={455}/></div>
          <div style={{fontSize:46,color:foam,marginTop:35}}>{item.species}{mode==='value'&&<b style={{color:gold}}>　+ {amount(item.cents,mode)}</b>}</div>
       </div>:null}
      <div style={{position:'absolute',bottom:101,width:'100%',color:gold,font:'bold 104px Georgia'}}>{amount(total,mode)}</div>
      <div style={{position:'absolute',bottom:42,width:'100%',fontSize:36}}>{row.fish.length?'Fish '+n+' of '+row.fish.length:'Empty basket'}{mode==='value'&&'   ·   Running total'}</div>
    </div>
    <div style={{position:'absolute',left:1330,top:267,fontSize:31,letterSpacing:4,color:foam}}>CATCH REPORT</div>
    {rows.map((r,i)=><div key={i} style={{position:'absolute',left:1330,top:350+i*126,width:480,height:106,borderBottom:'2px solid #40666a',color:i===index?gold:cream}}>
      <div style={{fontSize:Math.min(37,710/Math.max(1,r.name.length)),whiteSpace:'nowrap'}}>{i<index?'Awaiting basket':r.name}</div>
      <div style={{fontSize:39,fontWeight:700}}>{i<index?'':amount(i===index?total:r.score,mode)}</div>
    </div>)}
  </AbsoluteFill>
}

function Winners({rows,mode}){
  const frame=useCurrentFrame();
  const names=rows.filter(r=>r.rank===1).map(r=>r.name);
  return <AbsoluteFill style={{alignItems:'center',justifyContent:'center',paddingTop:98,opacity:interpolate(frame,[0,12],[0,1],clamp)}}>
    <div style={{fontSize:44,letterSpacing:7,color:gold,marginBottom:45}}>{rows.length===1?'PRACTICE COMPLETE':names.length>1?'SHARED FIRST PLACE':'WINNER'}</div>
    {names.map((name,i)=><div key={i} style={{fontFamily:'Georgia',fontWeight:700,fontSize:Math.min(names.length>2?80:130,2200/Math.max(name.length,1)),lineHeight:1.16}}>{name}</div>)}
    <div style={{fontSize:100,fontWeight:700,marginTop:40,color:gold}}>{rows.length?amount(rows[0].score,mode):'No results'}</div>
  </AbsoluteFill>
}

export function Results({mode,rows}){
  const {durationInFrames}=useVideoConfig();
  let start=0;
  return <AbsoluteFill style={{background:'radial-gradient(ellipse at 15% 20%, #194757, #081e28 83%)',color:cream,fontFamily:'Arial',fontVariantNumeric:'tabular-nums'}}>
    <div style={{position:'absolute',inset:46,border:'3px solid #cf9d58',borderRadius:46}}/>
    <div style={{position:'absolute',top:102,left:110,right:110,height:83,borderBottom:'2px solid #af8950',display:'flex',justifyContent:'space-between',alignItems:'baseline'}}>
      <b style={{font:'bold 57px Georgia'}}>ICE ANGLER</b>
      <span style={{fontSize:35,letterSpacing:3,color:gold}}>{rows[0]?.demo?'STAGED DEMO   /   ':''}{modes[mode].toUpperCase()}</span>
    </div>
    {rows.toReversed().map((row,i)=>{
      const from=start;
      start+=span(row,mode);
      return <Sequence key={i} name={'Basket · '+row.name} from={from} durationInFrames={span(row,mode)}>
        <Tally row={row} mode={mode} rows={rows} index={rows.length-1-i}/>
      </Sequence>
    })}
    <Sequence name="Final result" from={durationInFrames-120} durationInFrames={120}><Winners rows={rows} mode={mode}/></Sequence>
  </AbsoluteFill>
}
