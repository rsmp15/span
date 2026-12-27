// Span's local icon registry follows HeroUI's NodeLabel convention.
// Keep the registry static so search, the mobile drawer and desktop share the same SVGs.
import {
  Activity, AlignLeft, ArrowDownUp, ArrowLeftRight, ArrowUp, ArrowUpRight, AudioLines,
  BadgeCheck, Bell, BookOpen, Bookmark, Bot, Box, Braces, CalendarDays, ChartLine,
  ChartPie, Check, ChevronsUpDown, Circle, CircleAlert, CircleCheck,
  CircleDot, CircleX, ClipboardCheck, Columns2, Copy, CreditCard, Eye,
  FileCode2, FileDiff, Gauge, Grid2X2, Hash, Heart, House, Image as ImageIcon,
  Keyboard, Layers, LayoutGrid, List, ListChecks, ListFilter, ListTree, LoaderCircle,
  Lock, Menu, MessageCircle, MessagesSquare, Moon, MousePointerClick, Move,
  Palette, PanelBottom, PanelTop, Paperclip, PanelsTopLeft, Plus,
  Quote, Radio, Rows3, Scale, Search, Send, Settings2, ShoppingCart, SlidersHorizontal,
  Sparkles, Square, SquareCheck, SquareMousePointer, Star, Tag, Tags, TextCursorInput,
  ToggleRight, Type, User, UserPlus, Users, VolumeX, WandSparkles, Wrench, Zap,
  type LucideIcon,
} from "lucide-react";

export type Platform="flutter"|"swiftui"|"kotlin";
export function PlatformMark({id}:{id:Platform}) {
  return <svg className="sdk-mark" data-nav-icon={id} aria-hidden="true" viewBox="0 0 24 24" fill="none">
    {id==="flutter"?<>
      <path fill="#50c8fa" d="M13.9 1H21L7.6 14.4 4 10.9zM13.9 11.2H21L12.6 19.6 9 16z"/>
      <path fill="#1687d8" d="m9 16 3.6-3.5L21 21h-7.2Z"/>
      <path fill="#1359a7" d="m9 16 3.6-3.5 3.5 3.5-3.5 3.6Z"/>
    </>:id==="swiftui"?<>
      <path fill="#ff7845" d="M1 3.3c4.5 4.5 8 6.9 11.4 8.7L5.6 3.8c3.4 3 6.3 5.3 10.1 7.3C17 8 15.7 4.6 13.6 1.8c5.6 3.6 8.3 9.1 6.7 13.4 2.1 2.5 2.3 4.1 2 6.2-1.4-2.3-3.6-3.3-6-2.1C10.1 22.4 3.5 18.7 1 14c3.8 2.1 7.5 2.6 10.3 1.2C7.4 12.2 3.9 7.8 1 3.3Z"/>
    </>:<>
      <path fill="#43d697" d="M12 1 22 6.6v10.8L12 23l-10-5.6V6.6Z"/>
      <path fill="#4491fa" d="M2 6.6 12 12v11L2 17.4Z"/>
      <path fill="#1464b5" d="M22 6.6 12 12v11l10-5.6Z"/>
      <path fill="var(--background)" d="m12 6.5 4.9 2.7v5.6L12 17.5l-4.9-2.7V9.2Z"/>
    </>}
  </svg>
}
const icons:Record<string,LucideIcon>={
  overview:House,setup:BookOpen,implementation:Braces,performance:Gauge,mcp:Sparkles,licenses:Scale,components:LayoutGrid,
  buttons:MousePointerClick,forms:TextCursorInput,navigation:PanelsTopLeft,overlays:Layers,collections:Grid2X2,
  controls:SlidersHorizontal,feedback:MessageCircle,layout:Columns2,media:ImageIcon,typography:Type,"data-display":ChartPie,
  utilities:Wrench,glass:Box,advanced:Settings2,motion:Zap,
  button:SquareMousePointer,"close-button":CircleX,"link-button":ArrowUpRight,checkbox:SquareCheck,"control-field":SlidersHorizontal,
  description:AlignLeft,"field-error":CircleAlert,input:TextCursorInput,"input-group":Rows3,"input-otp":Hash,label:Tag,
  radio:CircleDot,"radio-group":Radio,"search-field":Search,select:ChevronsUpDown,"text-area":AlignLeft,"text-field":Type,
  accordion:Rows3,"list-group":List,tabs:PanelTop,"bottom-sheet":PanelBottom,dialog:PanelsTopLeft,popover:MessageCircle,
  portal:Layers,toast:Bell,menu:Menu,"sub-menu":ListTree,"tag-group":Tags,slider:SlidersHorizontal,switch:ToggleRight,
  alert:CircleAlert,skeleton:Square,"skeleton-group":LayoutGrid,spinner:LoaderCircle,card:CreditCard,view:Eye,
  separator:Rows3,surface:Layers,"theme-background":Moon,avatar:User,text:Type,chip:Tag,
  "pressable-feedback":MousePointerClick,"scroll-shadow":ArrowDownUp,"add-to-cart":ShoppingCart,
  "bookmark-button":Bookmark,"copy-button":Copy,"follow-button":UserPlus,"like-button":Heart,"lock-toggle":Lock,
  "mute-toggle":VolumeX,"notification-bell":Bell,"star-rating":Star,"upvote-button":ArrowUp,
  "slide-button":ArrowLeftRight,confetti:Sparkles,"color-picker":Palette,keypad:Keyboard,"multi-select":ListChecks,
  "otp-input":Hash,"range-slider":SlidersHorizontal,"wheel-picker":ArrowDownUp,"avatar-group":Users,
  "before-after":Columns2,"bouncy-accordion":Rows3,"expandable-control":ChevronsUpDown,"image-viewer":ImageIcon,
  "morphing-modal":PanelsTopLeft,"sortable-stack":Layers,"swipe-deck":CreditCard,"swipeable-list":List,
  "animated-badge":BadgeCheck,donut:ChartPie,"line-chart":ChartLine,loader:LoaderCircle,"loading-states":Circle,
  number:Hash,sparkline:Activity,"text-animation":Type,"voice-orb":AudioLines,"agent-activity":Bot,
  "approval-card":ClipboardCheck,citations:Quote,"code-block":FileCode2,"file-diff":FileDiff,"image-generation":WandSparkles,
  message:MessageCircle,"message-bubble":MessagesSquare,"message-scroller":List,"prompt-input":Send,
  "streaming-response":AlignLeft,"todo-list":ListChecks,"tool-approval":Check,"tool-result":CircleCheck,
  "navigation-bar":PanelBottom,"tab-bar":Rows3,"segmented-control":Columns2,toolbar:Settings2,sheet:PanelBottom,
  "search-bar":Search,autocomplete:TextCursorInput,"combo-box":ListFilter,"morph-tabs":PanelTop,"number-stepper":Plus,
  "progress-bar":LoaderCircle,"progress-circle":Circle,"date-picker":CalendarDays,"flip-card":CreditCard,timeline:ListTree,
  "model-selector":Bot,"chat-attachment":Paperclip,"parallax-carousel":Columns2,"stack-carousel":Layers,
  "swipe-actions":ArrowLeftRight,"draggable-card":Move,
};
export function NavIcon({id}:{id:string}) {
  if(id==="flutter"||id==="swiftui"||id==="kotlin")return <PlatformMark id={id}/>;
  const Icon=icons[id.replace(/^(motion|glass)-/,"")]??Box;
  return <Icon data-nav-icon={id} aria-hidden="true" size={16} strokeWidth={1.75}/>;
}
