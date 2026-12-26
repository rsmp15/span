package dev.span.ui

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch
import kotlin.math.abs
import kotlin.math.roundToInt

/** Original motion controls; no proprietary or upstream Pro artwork. */
data class SpanCarouselCard(val id: String, val title: String, val subtitle: String, val tint: Color)
@Composable
fun SpanMotionCarousel(entries: List<SpanCarouselCard>, onSettled: (String) -> Unit, modifier: Modifier = Modifier, stacked: Boolean = false) {
    if (entries.isEmpty()) return
    val pager = rememberPagerState(pageCount = { entries.size })
    val scope = rememberCoroutineScope()
    LaunchedEffect(pager.settledPage, entries) { entries.getOrNull(pager.settledPage)?.let { onSettled(it.id) } }
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        HorizontalPager(state = pager, contentPadding = PaddingValues(horizontal = if (stacked) 34.dp else 20.dp),
            pageSpacing = if (stacked) (-18).dp else 12.dp, modifier = Modifier.fillMaxWidth().testTag("advanced-carousel")) { page ->
            val item = entries[page]
            val delta = (pager.currentPage - page) + pager.currentPageOffsetFraction
            val distance = abs(delta).coerceIn(0f, 1f)
            val shape = RoundedCornerShape(24.dp)
            Box(Modifier.fillMaxWidth().height(175.dp).graphicsLayer {
                if (stacked) {
                    scaleX = 1f - distance * .16f
                    scaleY = 1f - distance * .14f
                    rotationZ = delta.coerceIn(-1f, 1f) * 4f
                } else {
                    scaleY = 1f - distance * .07f
                }
                alpha = 1f - distance * .18f
            }.clip(shape).background(Brush.linearGradient(listOf(item.tint, item.tint.copy(alpha = .76f))))) {
                Box(Modifier.align(Alignment.TopEnd).offset(x = 24.dp, y = (-28).dp).size(145.dp)
                    .graphicsLayer { translationX = if (stacked) 0f else delta * 44.dp.toPx() }
                    .clip(CircleShape).background(Color.White.copy(alpha = .16f)))
                Box(Modifier.align(Alignment.CenterEnd).offset(x = 10.dp, y = 28.dp).size(90.dp)
                    .graphicsLayer { translationX = if (stacked) 0f else delta * -26.dp.toPx() }
                    .clip(CircleShape).border(1.dp, Color.White.copy(alpha = .3f), CircleShape))
                Column(Modifier.align(Alignment.BottomStart).padding(19.dp), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                    Text(item.title, color = Color.White, style = MaterialTheme.typography.headlineSmall)
                    Text(item.subtitle, color = Color.White.copy(alpha = .85f), fontSize = 13.sp)
                }
            }
        }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            TextButton({ scope.launch { pager.animateScrollToPage((pager.currentPage - 1).coerceAtLeast(0)) } }, enabled = pager.currentPage > 0, modifier = Modifier.testTag("carousel-previous")) { Text("‹ Previous") }
            Text("${pager.currentPage + 1} / ${entries.size}", Modifier.testTag("carousel-page"), color = SpanTheme.colors.muted)
            TextButton({ scope.launch { pager.animateScrollToPage((pager.currentPage + 1).coerceAtMost(entries.lastIndex)) } }, enabled = pager.currentPage < entries.lastIndex, modifier = Modifier.testTag("carousel-next")) { Text("Next ›") }
        }
    }
}

/** Left swipe reveals independently actionable buttons; keyboard/accessibility users get Show actions. */
@Composable
fun SpanSwipeActions(title: String, detail: String, onSave: () -> Unit, onArchive: () -> Unit, modifier: Modifier = Modifier) {
    var revealed by remember { mutableStateOf(false) }
    var dragProgress by remember { mutableFloatStateOf(0f) }
    var dragging by remember { mutableStateOf(false) }
    val density = LocalDensity.current
    val maxPx = with(density) { 144.dp.toPx() }
    val offset by animateFloatAsState(if (dragging) dragProgress else if (revealed) -maxPx else 0f,
        spring(dampingRatio = .85f, stiffness = 640f), label = "swipe-reveal")
    val c = SpanTheme.colors
    val shape = RoundedCornerShape(17.dp)
    Box(modifier.fillMaxWidth().height(78.dp).clip(shape).background(c.secondary)) {
        Row(Modifier.align(Alignment.CenterEnd).width(144.dp).fillMaxHeight(), horizontalArrangement = Arrangement.End) {
            TextButton({ onSave(); revealed = false }, Modifier.weight(1f).fillMaxHeight().testTag("swipe-save")) { Text("Save") }
            TextButton({ onArchive(); revealed = false }, Modifier.weight(1f).fillMaxHeight().testTag("swipe-archive")) { Text("Archive", color = c.danger) }
        }
        Row(Modifier.offset { IntOffset(offset.roundToInt(), 0) }.fillMaxSize().clip(shape).background(c.surface)
            .border(1.dp, c.border, shape).testTag("swipe-row")
            .pointerInput(maxPx) {
                detectHorizontalDragGestures(onDragStart = { dragging = true; dragProgress = if (revealed) -maxPx else 0f },
                    onDragCancel = { dragging = false },
                    onDragEnd = { revealed = dragProgress < -maxPx * .45f; dragging = false }) { change, amount ->
                    change.consume(); dragProgress = (dragProgress + amount).coerceIn(-maxPx, 0f)
                }
            }.padding(horizontal = 12.dp), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(title, style = MaterialTheme.typography.titleMedium)
                Text(detail, fontSize = 12.sp, color = c.muted)
            }
            TextButton({ revealed = !revealed }, Modifier.testTag("swipe-show")) { Text(if (revealed) "Hide" else "Actions", fontSize = 11.sp) }
        }
    }
}

@Composable
fun SpanDraggableCard(title: String, subtitle: String, onDrop: (Float, Float) -> Unit, modifier: Modifier = Modifier, resetToken: Int = 0) {
    var x by remember(resetToken) { mutableFloatStateOf(0f) }
    var y by remember(resetToken) { mutableFloatStateOf(0f) }
    var dragging by remember(resetToken) { mutableStateOf(false) }
    val elevation by animateFloatAsState(if (dragging) 1.05f else 1f, spring(dampingRatio = .65f), label = "drag-lift")
    val c = SpanTheme.colors
    val density = LocalDensity.current
    BoxWithConstraints(modifier.fillMaxWidth().height(210.dp).clip(RoundedCornerShape(20.dp)).background(c.secondary).testTag("drag-stage")) {
        val width = minOf(maxWidth, 172.dp)
        val maxX = with(density) { (maxWidth - width).coerceAtLeast(0.dp).toPx() }
        val maxY = with(density) { (maxHeight - 100.dp).coerceAtLeast(0.dp).toPx() }
        LaunchedEffect(maxX,maxY) { x = x.coerceIn(0f,maxX); y = y.coerceIn(0f,maxY) }
        Text("Drag anywhere inside the stage", Modifier.align(Alignment.BottomCenter).padding(8.dp), fontSize = 12.sp, color = c.muted)
        ElevatedCard(Modifier.offset { IntOffset(x.roundToInt(), y.roundToInt()) }.size(width, 100.dp)
            .graphicsLayer { scaleX = elevation; scaleY = elevation }.testTag("draggable-card")
            .pointerInput(maxX,maxY,resetToken) {
                detectDragGestures(onDragStart = { dragging = true },
                    onDragEnd = { dragging = false; onDrop(if(maxX > 0) x / maxX else 0f, if(maxY > 0) y / maxY else 0f) },
                    onDragCancel = { dragging = false }) { change, amount ->
                    change.consume(); x = (x + amount.x).coerceIn(0f,maxX); y = (y + amount.y).coerceIn(0f,maxY)
                }
            }) {
            Column(Modifier.fillMaxSize().padding(14.dp), verticalArrangement = Arrangement.Center) {
                Text(title, style = MaterialTheme.typography.titleMedium)
                Text(subtitle, color = c.muted, fontSize = 12.sp)
            }
        }
    }
}
