package dev.span.catalog

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.span.ui.*

// Licensed Apache-2.0 example icon paths from the pinned HeroUI Native source.
private val exampleIcons=mapOf(
    "shopping-bag" to "M5.174 3h5.652a1.5 1.5 0 0 1 1.49 1.328l.808 7A1.5 1.5 0 0 1 11.634 13H4.366a1.5 1.5 0 0 1-1.49-1.672l.808-7A1.5 1.5 0 0 1 5.174 3m-2.98 1.156A3 3 0 0 1 5.174 1.5h5.652a3 3 0 0 1 2.98 2.656l.808 7a3 3 0 0 1-2.98 3.344H4.366a3 3 0 0 1-2.98-3.344zM5 5.25a.75.75 0 0 1 1.5 0v.25a1.5 1.5 0 1 0 3 0v-.25a.75.75 0 0 1 1.5 0v.25a3 3 0 0 1-6 0z",
    "receipt" to "M6.3 2L3.9.5L2 2v13.5l1.5-.776L4.9 14l2.4 1.5L9.7 14l2.4 1.5L14 14V.5l-1.5.776L11.1 2L8.7.5zm2.4.269L7.095 3.272l-.795.497l-.795-.497l-1.504-.94l-.501.395v10.308l.71-.367l.76-.393l.725.453L7.3 13.731l1.605-1.003l.795-.497l.795.497l1.504.94l.501-.395V2.965l-.71.367l-.76.393l-.725-.453zM5 6.5a.75.75 0 0 1 .75-.75h4.5a.75.75 0 0 1 0 1.5h-4.5A.75.75 0 0 1 5 6.5m.75 2.25a.75.75 0 0 0 0 1.5h2.5a.75.75 0 0 0 0-1.5z",
    "box" to "M13.5 10.421V5.475l-2 .714V8.25a.75.75 0 0 1-1.5 0V6.725l-2.25.804v6.088l4.777-1.792a1.5 1.5 0 0 0 .973-1.404m-2.254-5.734l1.6-.571a2 2 0 0 0-.175-.104L9.499 2.427a1.5 1.5 0 0 0-1.197-.063l-.941.353l3.724 1.862q.09.045.16.108M5.444 3.435l3.878 1.94l-2.273.811l-3.805-1.903q.108-.063.23-.109zm.806 4.029L2.5 5.589v5.057a1.5 1.5 0 0 0 .83 1.342l2.92 1.46zM1 5.579c0-.436.094-.856.266-1.236a.75.75 0 0 1 .2-.37c.342-.54.855-.968 1.48-1.203L7.777.96a3 3 0 0 1 2.394.125l3.172 1.586A3 3 0 0 1 15 5.354v5.067a3 3 0 0 1-1.947 2.809l-4.828 1.81a3 3 0 0 1-2.395-.125l-3.172-1.586A3 3 0 0 1 1 10.646z",
    "planet-earth" to "M8 13.5c1.63 0 3.094-.709 4.101-1.835A2.5 2.5 0 0 1 10.25 9.25V9a.75.75 0 0 0-.75-.75a2.25 2.25 0 0 1 0-4.5a.75.75 0 0 0 .75-.75v-.02a5.5 5.5 0 0 0-7.471 3.287A2.25 2.25 0 0 1 4.75 8.5c0 .414.336.75.75.75a2.25 2.25 0 0 1 1.265 4.11q.597.139 1.235.14m-3.491-1.25H5.5a.75.75 0 0 0 0-1.5A2.25 2.25 0 0 1 3.25 8.5a.75.75 0 0 0-.744-.75a5.49 5.49 0 0 0 2.003 4.5m8.241-2h.27A5.5 5.5 0 0 0 13.5 8c0-1.665-.74-3.158-1.91-4.166A2.25 2.25 0 0 1 9.5 5.25a.75.75 0 1 0 0 1.5A2.25 2.25 0 0 1 11.75 9v.25a1 1 0 0 0 1 1M8 15A7 7 0 1 0 8 1a7 7 0 0 0 0 14",
    "three-diagonal" to "M6.702 3.013L8 3.5V2.386A2 2 0 0 1 10.702.513l3.351 1.257A3 3 0 0 1 16 4.579v4.035a2 2 0 0 1-2.702 1.873L12 10v1.114a2 2 0 0 1-2.702 1.873L8 12.5v1.114a2 2 0 0 1-2.702 1.873L1.947 14.23A3 3 0 0 1 0 11.421V7.386a2 2 0 0 1 2.702-1.873L4 6V4.886a2 2 0 0 1 2.702-1.873M5.5 6.563l.553.207A3 3 0 0 1 8 9.579v1.319l1.824.684a.5.5 0 0 0 .676-.468V7.079a1.5 1.5 0 0 0-.973-1.405L6.176 4.418a.5.5 0 0 0-.676.468zm4.553-2.293L9.5 4.062V2.386a.5.5 0 0 1 .676-.468l3.35 1.256c.586.22.974.78.974 1.405v4.035a.5.5 0 0 1-.676.468L12 8.398V7.079a3 3 0 0 0-1.947-2.809M1.5 11.421V7.386a.5.5 0 0 1 .676-.468l3.35 1.257c.586.219.974.779.974 1.404v4.035a.5.5 0 0 1-.676.468l-3.35-1.257a1.5 1.5 0 0 1-.974-1.404",
    "cubes-three" to "M6.5 2h3a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1h-3a1 1 0 0 1-1-1V3a1 1 0 0 1 1-1M4 3A2.5 2.5 0 0 1 6.5.5h3A2.5 2.5 0 0 1 12 3v3c0 .356-.074.694-.208 1H13a2.5 2.5 0 0 1 2.5 2.5v3A2.5 2.5 0 0 1 13 15H3a2.5 2.5 0 0 1-2.5-2.5v-3A2.5 2.5 0 0 1 3 7h1.208A2.5 2.5 0 0 1 4 6zm2.25 5.5a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1H3a1 1 0 0 1-1-1v-3a1 1 0 0 1 1-1zm3.5 5a1 1 0 0 1-1-1v-3a1 1 0 0 1 1-1H13a1 1 0 0 1 1 1v3a1 1 0 0 1-1 1z",
    "magic-wand" to "m11.1 5.894l-.412.903l.671.732l1.356 1.48l-1.994-.227l-.986-.113l-.49.864l-.987 1.747l-.4-1.967l-.198-.972l-.973-.198l-1.966-.4l1.746-.989l.864-.489l-.112-.986l-.227-1.994L8.47 4.641l.732.67l.903-.411l1.826-.832zM7.02 1.276l2.465 2.26l3.043-1.387c.842-.384 1.708.483 1.325 1.324l-1.387 3.043l2.259 2.465c.625.682.069 1.774-.85 1.67l-3.323-.38l-1.646 2.911c-.456.805-1.666.613-1.85-.293l-.667-3.277l-3.277-.666c-.906-.185-1.098-1.395-.293-1.85l2.91-1.647l-.378-3.322c-.105-.92.987-1.476 1.669-.85M5.53 11.53a.75.75 0 1 0-1.06-1.06l-3.5 3.5a.75.75 0 1 0 1.06 1.06z",
    "persons" to "M5.5 6a1.5 1.5 0 1 0 0-3a1.5 1.5 0 0 0 0 3m0 1.5a3 3 0 1 0 0-6a3 3 0 0 0 0 6m-3.029 2.886c-.777.54-.971 1.063-.971 1.306c0 .446.362.808.808.808h6.384a.81.81 0 0 0 .808-.808c0-.244-.194-.767-.971-1.306C7.792 9.875 6.719 9.5 5.5 9.5s-2.292.375-3.029.886M0 11.692C0 9.846 2.475 8 5.5 8c1.18 0 2.278.281 3.177.734A5.67 5.67 0 0 1 11.5 8c2.475 0 4.5 1.538 4.5 3.077A1.923 1.923 0 0 1 14.077 13h-3.483c-.416.604-1.113 1-1.902 1H2.308A2.31 2.31 0 0 1 0 11.692m10.991-.192h3.086c.234 0 .423-.19.423-.423c0-.103-.096-.472-.688-.89c-.554-.393-1.375-.687-2.312-.687c-.517 0-.999.09-1.42.236c.526.534.854 1.146.911 1.764M12.5 5a1 1 0 1 1-2 0a1 1 0 0 1 2 0M14 5a2.5 2.5 0 1 1-5 0a2.5 2.5 0 0 1 5 0",
    "plus" to "M8 1.75a.75.75 0 0 1 .75.75v4.75h4.75a.75.75 0 0 1 0 1.5H8.75v4.75a.75.75 0 0 1-1.5 0V8.75H2.5a.75.75 0 0 1 0-1.5h4.75V2.5A.75.75 0 0 1 8 1.75",
    "minus" to "M1.75 8a.75.75 0 0 1 .75-.75h11a.75.75 0 0 1 0 1.5h-11A.75.75 0 0 1 1.75 8",
    "x-mark" to "M3.47 3.47a.75.75 0 0 1 1.06 0L8 6.94l3.47-3.47a.75.75 0 1 1 1.06 1.06L9.06 8l3.47 3.47a.75.75 0 1 1-1.06 1.06L8 9.06l-3.47 3.47a.75.75 0 0 1-1.06-1.06L6.94 8L3.47 4.53a.75.75 0 0 1 0-1.06",
)
private data class AccordionSample(val id:String,val title:String,val icon:String,val body:String)
private val orderSamples=listOf(
    AccordionSample("1","How do I place an order?","shopping-bag","Add items to your cart, then open checkout to pay by card or wallet. We'll email your confirmation within a few minutes."),
    AccordionSample("2","Can I modify or cancel my order?","receipt","You can change or cancel an order free of charge within two hours of placing it. After that your parcel may already be packed, so contact support and we'll help where we can."),
    AccordionSample("3","How much does shipping cost?","box","Standard delivery is free on orders over \$50. Below that it's a flat \$4.99."),
    AccordionSample("4","Do you ship internationally?","planet-earth","We deliver to more than 60 countries, usually within 7 to 14 business days. Any customs duties are calculated and shown at checkout before you pay.")
)
private val craftSamples=listOf(
    AccordionSample("1","What is design engineering?","three-diagonal","The intersection of creative vision and technical implementation - empowering you to identify interface challenges and craft solutions from scratch."),
    AccordionSample("2","What defines UI craftsmanship?","cubes-three","The art of building things with excellence - achieving platform mastery so you're never constrained by frameworks or tooling"),
    AccordionSample("3","Why is craftsmanship important?","magic-wand","Because it transcends mere functionality - it's about creating experiences that feel intuitive: accessible, robust and maintainable."),
    AccordionSample("4","Who should embrace this?","persons","Creative coders and technical designers - individuals prepared to move beyond copy-paste solutions and evolve into builders who *can create anything*.")
)
@Composable private fun RefText(text:String,modifier:Modifier=Modifier,size:Int=16,line:Int=24,color:Color=SpanTheme.colors.foreground){
    Text(text,modifier,color=color,style=TextStyle(fontSize=size.sp,lineHeight=line.sp,fontWeight=FontWeight.Normal,
        fontFamily=FontFamily.SansSerif,letterSpacing=0.sp,platformStyle=PlatformTextStyle(includeFontPadding=true)))
}
@Composable private fun RefIcon(name:String,size:Int=16,color:Color=SpanTheme.colors.muted,modifier:Modifier=Modifier){
    SpanHeroSvgPath(exampleIcons.getValue(name),16f,size.dp,modifier,color)
}
@Composable private fun VariantPicker(names:List<String>,selected:Int,onSelected:(Int)->Unit){
    Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(6.dp)){
        names.forEachIndexed{i,label->FilterChip(i==selected,{onSelected(i)},label={Text(label,fontSize=12.sp)})}
    }
}
@Composable private fun CustomAccordionIndicator(expanded:Boolean,depth:Boolean=false){
    val c=SpanTheme.colors
    Box(Modifier.size(20.dp),contentAlignment=Alignment.Center){
        AnimatedContent(expanded,transitionSpec={
            scaleIn(tween(200,easing=SpanHeroTiming.EaseInOut),initialScale=0f) togetherWith scaleOut(tween(200,easing=SpanHeroTiming.EaseInOut),targetScale=0f)
        },label="custom accordion indicator"){open->
            if(depth&&open){
                val angle=remember{Animatable(-210f)}
                val opacity=remember{Animatable(.5f)}
                LaunchedEffect(Unit){angle.animateTo(0f,tween(250,easing=SpanHeroTiming.EaseInOut))}
                LaunchedEffect(Unit){opacity.animateTo(1f,tween(250,easing=SpanHeroTiming.EaseInOut))}
                RefIcon("x-mark",14,c.muted,Modifier.rotate(angle.value).alpha(opacity.value))
            }else RefIcon(if(open)"minus"else"plus",14,c.muted)
        }
    }
}
@Composable fun HeroAccordionVariants(){
    val names=listOf("Default variant","Surface variant","Multiple selection","Without separators","Custom indicator","Custom entering animation","With depth effect")
    var variant by remember{mutableIntStateOf(0)}
    Column(verticalArrangement=Arrangement.spacedBy(16.dp)){
        VariantPicker(names,variant){variant=it}
        key(variant){
            if(variant==6)DepthAccordionExample() else{
                var selected by remember{mutableStateOf(when(variant){0->setOf("2");2->setOf("1","3");else->emptySet()})}
                val rows=when(variant){2,3,5->orderSamples.take(3);4->orderSamples.take(2);else->orderSamples}
                SpanAccordionGroup(
                    entries=rows.mapIndexed{index,sample->
                        SpanAccordionEntry(sample.id,sample.title,
                            leading={RefIcon(sample.icon)},
                            indicator=if(variant==4)({open->CustomAccordionIndicator(open)})else null,
                            indicatorSpring=if(variant==5)SpanHeroSpring((60-index*10).toFloat(),900f,3f)else SpanHeroSpring(140f,1000f,4f),
                            entering=if(variant==5)listOf(SpanAccordionEnter.FromRight,SpanAccordionEnter.FromLeft,SpanAccordionEnter.Zoom)[index]else SpanAccordionEnter.Fade,
                            enteringDelayMillis=if(variant==5)50 else 0,enteringDurationMillis=if(variant==5)300 else 200){
                            RefText(sample.body,Modifier.padding(horizontal=28.dp),line=26,color=SpanTheme.colors.muted)
                        }
                    },selected=selected,onSelectedChange={selected=it},
                    variant=if(variant in listOf(1,2,4,5))SpanAccordionVariant.Surface else SpanAccordionVariant.Default,
                    selection=if(variant==2)SpanAccordionSelection.Multiple else SpanAccordionSelection.Single,
                    hideSeparator=variant==3
                )
            }
        }
    }
}
@Composable private fun DepthAccordionExample(){
    var expanded by remember{mutableStateOf("2")};var depth by remember{mutableStateOf(true)};val c=SpanTheme.colors
    val spring=SpanHeroSpring(70f,1000f,2f)
    val selectedIndex=craftSamples.indexOfFirst{it.id==expanded}
    Column(verticalArrangement=Arrangement.spacedBy(0.dp)){
        craftSamples.forEachIndexed{index,item->key(item.id){
            val selected=expanded==item.id
            val scale by animateFloatAsState(if(depth&&!selected).9f else 1f,tween(200,easing=SpanHeroTiming.EaseOut),label="depth scale")
            val gap=if(selected){if(depth)16.dp else 24.dp}else 0.dp
            val before=selectedIndex>=0&&index==selectedIndex-1
            val after=selectedIndex>=0&&index==selectedIndex+1
            val top=if(selected||index==0||after)16.dp else 0.dp
            val bottom=if(selected||before)16.dp else if(index==craftSamples.lastIndex)24.dp else 0.dp
            Column(Modifier.fillMaxWidth().padding(top=if(index!=0)gap else 0.dp,bottom=if(index!=craftSamples.lastIndex)gap else 0.dp).graphicsLayer{scaleX=scale;scaleY=scale}
                .clip(RoundedCornerShape(topStart=top,topEnd=top,bottomStart=bottom,bottomEnd=bottom)).background(c.surface)){
                SpanAccordionGroup(listOf(SpanAccordionEntry(item.id,item.title,leading={RefIcon(item.icon)},
                    indicator={CustomAccordionIndicator(it,depth=true)}){RefText(item.body,Modifier.padding(horizontal=8.dp),line=26,color=c.muted)}),
                    if(selected)setOf(item.id)else emptySet(),{expanded=it.firstOrNull().orEmpty()},hideSeparator=true,layoutSpring=spring)
                if(index<craftSamples.lastIndex&&!before&&!selected&&index+1!=selectedIndex){
                    val h=with(LocalDensity.current){1.toDp()}
                    Box(Modifier.fillMaxWidth().padding(horizontal=12.dp).height(h).background(c.separator))
                }
            }
        }}
        Spacer(Modifier.height(24.dp))
        SpanControlField("Depth","Enable depth effect for the accordion"){SpanSwitch(depth,{depth=it})}
    }
}

@Composable fun HeroCheckboxVariants(){
    val names=listOf("Basic usage","States","Custom styles")
    var variant by remember{mutableIntStateOf(0)}
    val c=SpanTheme.colors
    Column(verticalArrangement=Arrangement.spacedBy(20.dp)){
        VariantPicker(names,variant){variant=it}
        key(variant){
            when(variant){
                0->{
                    var fields by remember{mutableStateOf(listOf(true,false,false))}
                    val labels=listOf("Subscribe to newsletter","Marketing communications","Accept terms and conditions")
                    val sub=listOf("Get weekly updates about new features and tips","Receive promotional emails and special offers","Agree to our Terms of Service and Privacy Policy")
                    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp)).background(c.surface).padding(horizontal=16.dp,vertical=20.dp)){
                        labels.forEachIndexed{i,label->
                            if(i>0){val h=with(LocalDensity.current){1.toDp()};Box(Modifier.fillMaxWidth().padding(vertical=16.dp).height(h).background(c.separator))}
                            SpanCheckboxField(fields[i],{value->fields=fields.toMutableList().also{it[i]=value}},label,sub[i])
                        }
                    }
                }
                1->{
                    var selected by remember{mutableStateOf(listOf(true,true,true))}
                    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.Center){
                        listOf("Default","Invalid","Disabled").forEachIndexed{i,label->
                            if(i>0)Spacer(Modifier.width(32.dp))
                            Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(8.dp)){
                                SpanCheckbox(selected[i],{value->selected=selected.toMutableList().also{it[i]=value}},invalid=i==1,enabled=i!=2,label=label)
                                RefText(label,size=12,line=16,color=c.muted)
                            }
                        }
                    }
                }
                else->CustomCheckboxStyles()
            }
        }
    }
}
@Composable private fun CustomCheckboxStyles(){
    var selected by remember{mutableStateOf(listOf(true,true,true))}
    fun change(i:Int,value:Boolean){selected=selected.toMutableList().also{it[i]=value}}
    Column(Modifier.fillMaxWidth().padding(vertical=16.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(48.dp)){
        SpanCheckbox(selected[0],{change(0,it)},label="Custom yellow checkbox",
            style=SpanCheckboxStyle(radius=12.dp,background=Color(0xFFFACC15),overflowVisible=true),
            indicatorStyle=SpanCheckboxIndicatorStyle(background=Color.Transparent,size=32.dp,strokeWidth=1.5f,color=Color.Blue,
                unselectedX=(-3).dp,selectedX=3.dp,offsetY=(-2).dp,enterMillis=350,exitMillis=200))
        SpanCheckbox(selected[1],{change(1,it)},label="Custom layered checkbox",
            style=SpanCheckboxStyle(size=32.dp,radius=4.dp,background=Color(0xFF3730A3),overflowVisible=true,rootPressAnimation=false),
            customIndicator={checked,pressed->
                val offset by animateDpAsState(if(pressed)0.dp else 3.dp,tween(100,easing=SpanHeroTiming.Default),label="custom layered offset")
                Box(Modifier.size(32.dp).offset(x=offset,y=offset).clip(RoundedCornerShape(4.dp)).background(Color(0xFFF472B6)),contentAlignment=Alignment.Center){
                    AnimatedContent(checked,transitionSpec={scaleIn(tween(300),initialScale=.5f) togetherWith ExitTransition.None},label="custom selected icon"){on->
                        Canvas(Modifier.size(if(on)14.dp else 16.dp)){
                            val w=size.width;val h=size.height
                            if(on){drawLine(Color.White,Offset(w*.08f,h*.50f),Offset(w*.38f,h*.8f),2.5.dp.toPx(),StrokeCap.Round);drawLine(Color.White,Offset(w*.38f,h*.8f),Offset(w*.92f,h*.18f),2.5.dp.toPx(),StrokeCap.Round)}
                            else{drawLine(Color.White,Offset(w*.18f,h*.18f),Offset(w*.82f,h*.82f),2.5.dp.toPx(),StrokeCap.Round);drawLine(Color.White,Offset(w*.82f,h*.18f),Offset(w*.18f,h*.82f),2.5.dp.toPx(),StrokeCap.Round)}
                        }
                    }
                }
            })
        SpanCheckbox(selected[2],{change(2,it)},label="Custom sun and moon checkbox",
            style=SpanCheckboxStyle(size=48.dp,radius=24.dp,background=Color(0xFFE2E8F0)),
            customIndicator={checked,_->
                AnimatedContent(checked,transitionSpec={slideInHorizontally(spring()){if(targetState)-it else it}+fadeIn()+scaleIn(spring(),initialScale=.5f) togetherWith ExitTransition.None},label="custom sun moon"){
                    Box(Modifier.size(48.dp).clip(CircleShape).background(if(it)Color(0xFFE2E8F0)else Color(0xFF1E293B)),contentAlignment=Alignment.Center){
                        Canvas(Modifier.size(if(it)24.dp else 20.dp)){
                            val r=size.minDimension
                            if(it){
                                val tone=Color(0xFF1E293B);drawCircle(tone,r*.25f)
                                repeat(8){n->val a=n*Math.PI/4;val d=Offset(kotlin.math.cos(a).toFloat(),kotlin.math.sin(a).toFloat());drawLine(tone,center+d*r*.35f,center+d*r*.48f,2.dp.toPx(),StrokeCap.Round)}
                            }else{
                                drawCircle(Color(0xFFE2E8F0),r*.45f)
                                drawCircle(Color(0xFF1E293B),r*.39f,center+Offset(r*.19f,-r*.16f))
                            }
                        }
                    }
                }
            })
    }
}
