// Original Span mark. The two mirrored halves share a single cut and a beveled edge.
export function SpanPrism(){
  return <svg className="span-prism" viewBox="0 0 610 402" aria-hidden="true" fill="none">
    <defs>
      <radialGradient id="prism-aura">
        <stop stopColor="#9271ff" stopOpacity=".66"/><stop offset=".46" stopColor="#754aff" stopOpacity=".32"/>
        <stop offset="1" stopColor="#4d46f5" stopOpacity="0"/>
      </radialGradient>
      <linearGradient id="prism-top" x1=".09" y1=".8" x2=".94" y2=".1">
        <stop stopColor="#3116c6"/><stop offset=".19" stopColor="#6f51ff"/>
        <stop offset=".41" stopColor="#a78bff"/><stop offset=".51" stopColor="#bcafff"/>
        <stop offset=".68" stopColor="#8667fc"/><stop offset=".84" stopColor="#6652f5"/><stop offset="1" stopColor="#bbb8ff"/>
      </linearGradient>
      <linearGradient id="prism-bottom" x1=".02" y1=".8" x2=".86" y2=".1">
        <stop stopColor="#9ceeff"/><stop offset=".16" stopColor="#69acff"/><stop offset=".35" stopColor="#6064f9"/>
        <stop offset=".64" stopColor="#5d34ef"/><stop offset=".83" stopColor="#7656ff"/><stop offset="1" stopColor="#986dff"/>
      </linearGradient>
      <linearGradient id="prism-cut" x1="0" y1=".1" x2="1" y2="0">
        <stop stopColor="#6e54ec"/><stop offset=".045" stopColor="#cec6ff"/><stop offset=".085" stopColor="#7455ec"/>
        <stop offset=".28" stopColor="#26145d"/><stop offset=".43" stopColor="#4d31e5"/>
        <stop offset=".63" stopColor="#c4acff"/><stop offset=".76" stopColor="#754bf9"/>
        <stop offset="1" stopColor="#1c0b87"/>
      </linearGradient>
      <linearGradient id="prism-glint" x2=".97" y2=".22">
        <stop stopColor="#ecfaff"/><stop offset=".29" stopColor="white" stopOpacity=".3"/>
        <stop offset=".44" stopColor="#fff"/><stop offset=".8" stopColor="#d8ccff" stopOpacity=".18"/>
        <stop offset="1" stopColor="#dcfbff"/>
      </linearGradient>
      <linearGradient id="prism-rail" x2="0" y2="1">
        <stop stopColor="#d7d2ff"/><stop offset=".15" stopColor="#6645ee"/>
        <stop offset=".48" stopColor="#3517b3"/><stop offset="1" stopColor="#8c6cff"/>
      </linearGradient>
      <linearGradient id="prism-ray" x1="0" x2="1">
        <stop stopColor="#826bff" stopOpacity="0"/><stop offset=".55" stopColor="#a294ff" stopOpacity=".55"/>
        <stop offset="1" stopColor="#7861ef" stopOpacity="0"/>
      </linearGradient>
      <pattern id="prism-dots" width="18" height="18" patternUnits="userSpaceOnUse">
        <circle cx="2" cy="2" r=".85" fill="currentColor"/>
      </pattern>
      <mask id="prism-fade"><ellipse cx="310" cy="201" rx="304" ry="224" fill="url(#prism-aura)"/></mask>
      <path id="prism-face" d="M-153 -7Q-157 -7 -154 -11L-43 -135Q-40 -138 -35 -138H145Q152 -138 148 -133L75 -52Q72 -49 67 -49H10L-26 -10Q-29 -7 -34 -7Z"/>
      <g id="prism-spark" stroke="currentColor" strokeWidth="1.2"><path d="M-5 0h10M0 -5V5"/></g>
    </defs>
    <ellipse cx="320" cy="201" rx="305" ry="200" fill="url(#prism-aura)" className="prism-glow"/>
    <rect width="610" height="402" mask="url(#prism-fade)" fill="url(#prism-dots)"/>
    <g stroke="url(#prism-ray)" transform="rotate(-36 310 201)">
      {[-141,-121,-76,-70,-64,0,60,67,121,139].map(y=><path key={y} d={"M-20 "+(201+y)+"h656"}/>)}
    </g>
    <g opacity=".48">
      <use href="#prism-spark" x="92" y="146"/><use href="#prism-spark" x="524" y="253"/>
      <use href="#prism-spark" x="182" y="74"/><use href="#prism-spark" x="452" y="326"/>
    </g>
    <g transform="translate(320 191) rotate(-10) skewX(-9)">
      <g strokeLinejoin="round">
        <path d="M-154 -10L-154 14Q-154 17 -150 17H-32L8 -25H70L149 -112V-136Z" fill="url(#prism-cut)" stroke="#9a80ff"/>
        <path d="M-31 -7V17L9 -25V-49Z" fill="url(#prism-rail)"/>
        <path d="M70 -49V-25L149 -112V-136Z" fill="url(#prism-rail)"/>
        <path d="M-153 -2H-30L10 -44H70L149 -131M-153 12H-31L10 -30H70L149 -117" stroke="#cbb7ff" strokeOpacity=".45"/>
        <use href="#prism-face" fill="url(#prism-top)" stroke="url(#prism-glint)" strokeWidth="2"/>
        <path d="M-151 -10L-40 -135H145L-36 -132Z" fill="white" opacity=".7"/>
        <path d="M-147 -10L-37 -132H50L-109 -10Z" fill="white" opacity=".09"/>
        <path d="M-42 -12L69 -134H142L34 -53H7L-32 -12Z" fill="#fff" opacity=".075"/>
        <path d="M-149 -10H-32L8 -52H69L143 -134" stroke="url(#prism-glint)" strokeWidth="2.6"/>
        <path d="M-149 136V157Q-149 162 -144 162H37L42 159L155 34V9L39 135Z" fill="url(#prism-cut)" stroke="#9887ff"/>
        <path d="M39 138V161L154 35V10Z" fill="url(#prism-rail)"/>
        <path d="M-149 143H39L155 15M-149 156H39L155 29" stroke="#b8aaff" strokeOpacity=".6"/>
        <use href="#prism-face" transform="rotate(180)" fill="url(#prism-bottom)" stroke="url(#prism-glint)" strokeWidth="2"/>
        <path d="M-144 135L-70 52H-8L31 10H151" stroke="url(#prism-glint)" strokeWidth="3"/>
        <path d="M-145 135L-70 52H-11L-107 135ZM-86 134L32 10H121L-46 134Z" fill="#fff" opacity=".095"/>
        <path d="M-145 136H38L150 11L36 132Z" fill="#b9ddff" opacity=".8"/>
      </g>
    </g>
  </svg>
}
