package dev.span.ui

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** Original Span controls using Compose Material and foundation primitives. */
data class SpanAdvancedChoice(val id: String, val label: String, val description: String? = null, val enabled: Boolean = true)

/** Editable filter, separate committed choice, no synthetic input events. */
@Composable
fun SpanAutocomplete(
    query: String, onQueryChange: (String) -> Unit,
    choices: List<SpanAdvancedChoice>, onSelect: (SpanAdvancedChoice) -> Unit,
    modifier: Modifier = Modifier, label: String = "Search", allowCustom: Boolean = false,
    onCustom: (String) -> Unit = {}
) {
    var expanded by remember { mutableStateOf(false) }
    val focus = LocalFocusManager.current
    val results = choices.filter { it.label.contains(query, ignoreCase = true) }
    val customAvailable = allowCustom && query.isNotBlank() && choices.none { it.label.equals(query, ignoreCase = true) }
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(6.dp)) {
        OutlinedTextField(
            value = query, onValueChange = { onQueryChange(it); expanded = true },
            modifier = Modifier.fillMaxWidth().testTag("advanced-choice-input"),
            label = { Text(label) }, singleLine = true,
            trailingIcon = {
                TextButton({ expanded = !expanded }) { Text(if (expanded) "Close" else "Options") }
            }, shape = RoundedCornerShape(15.dp)
        )
        if (expanded) {
            Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp),
                color = SpanTheme.colors.surface, border = androidx.compose.foundation.BorderStroke(1.dp, SpanTheme.colors.border)) {
                Column(Modifier.padding(4.dp)) {
                    results.take(6).forEach { choice ->
                        DropdownMenuItem(
                            text = { Column { Text(choice.label); choice.description?.let { Text(it, style = MaterialTheme.typography.bodySmall, color = SpanTheme.colors.muted) } } },
                            onClick = { onSelect(choice); expanded = false; focus.clearFocus() }, enabled = choice.enabled,
                            modifier = Modifier.testTag("choice-${choice.id}")
                        )
                    }
                    if (customAvailable) DropdownMenuItem(
                        text = { Text("Use \"$query\"") },
                        onClick = { onCustom(query.trim()); expanded = false; focus.clearFocus() },
                        modifier = Modifier.testTag("custom-choice")
                    )
                    if (results.isEmpty() && !customAvailable) Text("No matching choices", Modifier.padding(12.dp), color = SpanTheme.colors.muted)
                }
            }
        }
    }
}

/** Animated selection indicator with accessible selectable items. */
@Composable
fun SpanMorphTabs(tabs: List<SpanAdvancedChoice>, selectedId: String, onChange: (String)->Unit, modifier: Modifier = Modifier) {
    if (tabs.isEmpty()) return
    val selected = tabs.indexOfFirst { it.id == selectedId }.coerceAtLeast(0)
    val position by animateFloatAsState(selected.toFloat(), spring(dampingRatio = .76f, stiffness = 500f), label = "morph-tab-indicator")
    val colors = SpanTheme.colors
    BoxWithConstraints(modifier.fillMaxWidth().height(52.dp).clip(RoundedCornerShape(18.dp)).background(colors.default).padding(5.dp)) {
        val width = maxWidth / tabs.size
        Box(Modifier.offset(x = width * position).width(width).fillMaxHeight().clip(RoundedCornerShape(14.dp)).background(colors.surface))
        Row(Modifier.fillMaxSize()) {
            tabs.forEach { entry ->
                Box(
                    Modifier.weight(1f).fillMaxHeight().clip(RoundedCornerShape(14.dp))
                        .selectable(selectedId == entry.id, enabled = entry.enabled, role = Role.Tab) { onChange(entry.id) },
                    contentAlignment = Alignment.Center
                ) {
                    Text(entry.label, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis,
                        fontWeight = if (selectedId == entry.id) FontWeight.SemiBold else FontWeight.Normal,
                        color = if (selectedId == entry.id) colors.foreground else colors.muted)
                }
            }
        }
    }
}

@Composable
fun SpanNumberStepper(value: Int, onChange: (Int) -> Unit, modifier: Modifier = Modifier, range: IntRange = 0..99, step: Int = 1) {
    require(step > 0 && !range.isEmpty())
    val safe = value.coerceIn(range)
    Row(modifier.clip(RoundedCornerShape(16.dp)).border(1.dp, SpanTheme.colors.border, RoundedCornerShape(16.dp)).padding(4.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
        OutlinedButton({ onChange((safe.toLong() - step).coerceAtLeast(range.first.toLong()).toInt()) }, enabled = safe > range.first,
            modifier = Modifier.sizeIn(minWidth = 48.dp).testTag("step-decrease"), contentPadding = PaddingValues(8.dp)) { Text("−", fontSize = 22.sp) }
        Text(safe.toString(), Modifier.widthIn(min = 40.dp).testTag("step-value"), fontSize = 22.sp, fontWeight = FontWeight.SemiBold)
        Button({ onChange((safe.toLong() + step).coerceAtMost(range.last.toLong()).toInt()) }, enabled = safe < range.last,
            modifier = Modifier.sizeIn(minWidth = 48.dp).testTag("step-increase"), contentPadding = PaddingValues(8.dp)) { Text("+", fontSize = 22.sp) }
    }
}

@Composable
fun SpanAdaptiveProgress(progress: Float, modifier: Modifier = Modifier, circular: Boolean = false, label: String = "Progress") {
    val animated by animateFloatAsState(progress.coerceIn(0f, 1f), tween(500), label = "progress")
    val c = SpanTheme.colors
    Column(modifier, verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text(label, fontWeight = FontWeight.Medium)
            Text("${(progress.coerceIn(0f,1f) * 100).toInt()}%", Modifier.testTag("progress-label"), color = c.muted)
        }
        if (circular) {
            Box(Modifier.size(104.dp).align(Alignment.CenterHorizontally), contentAlignment = Alignment.Center) {
                CircularProgressIndicator(progress = { animated }, modifier = Modifier.fillMaxSize(), color = c.accent, trackColor = c.default, strokeWidth = 8.dp)
                Text("${(animated * 100).toInt()}%", fontSize = 20.sp, fontWeight = FontWeight.SemiBold)
            }
        } else LinearProgressIndicator(progress = { animated }, modifier = Modifier.fillMaxWidth().height(9.dp).clip(RoundedCornerShape(20.dp)), color = c.accent, trackColor = c.default)
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SpanDatePicker(valueMillis: Long?, onChange: (Long) -> Unit, modifier: Modifier = Modifier, label: String = "Date") {
    var show by remember { mutableStateOf(false) }
    val date = valueMillis?.let {
        java.text.DateFormat.getDateInstance(java.text.DateFormat.MEDIUM).apply { timeZone = java.util.TimeZone.getTimeZone("UTC") }.format(java.util.Date(it))
    }
    OutlinedButton({ show = true }, modifier.fillMaxWidth().testTag("date-trigger"), shape = RoundedCornerShape(14.dp)) { Text(date ?: label) }
    if (show) {
        val state = rememberDatePickerState(initialSelectedDateMillis = valueMillis ?: System.currentTimeMillis())
        DatePickerDialog(onDismissRequest = { show = false }, confirmButton = {
            TextButton({
                state.selectedDateMillis?.let(onChange)
                show = false
            }, enabled = state.selectedDateMillis != null, modifier = Modifier.testTag("date-confirm")) { Text("Confirm") }
        }, dismissButton = { TextButton({ show = false }) { Text("Cancel") } }) { DatePicker(state) }
    }
}

@Composable
fun SpanFlipCard(flipped: Boolean, onFlip: () -> Unit, modifier: Modifier = Modifier,
    front: @Composable ColumnScope.() -> Unit, back: @Composable ColumnScope.() -> Unit) {
    val angle by animateFloatAsState(if (flipped) 180f else 0f, tween(durationMillis = 460), label = "card-turn")
    val isBack = angle >= 90f
    val shape = RoundedCornerShape(22.dp)
    Surface(modifier.fillMaxWidth().heightIn(min = 148.dp).graphicsLayer {
        rotationY = if (isBack) angle - 180f else angle
        cameraDistance = 14f * density
    }.testTag("flip-card").clickable(role = Role.Button, onClickLabel = "Flip card", onClick = onFlip),
        shape = shape, color = if (isBack) SpanTheme.colors.secondary else SpanTheme.colors.accent,
        contentColor = if (isBack) SpanTheme.colors.foreground else SpanTheme.colors.accentForeground) {
        Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(10.dp), content = if (isBack) back else front)
    }
}

data class SpanTimelineEvent(val id: String, val title: String, val description: String)
@Composable
fun SpanTimeline(events: List<SpanTimelineEvent>, selected: String, onSelect: (String) -> Unit, modifier: Modifier = Modifier) {
    val c = SpanTheme.colors
    Column(modifier.fillMaxWidth()) {
        events.forEachIndexed { index, event ->
            val active = event.id == selected
            Row(Modifier.fillMaxWidth().selectable(active, role = Role.RadioButton) { onSelect(event.id) }, verticalAlignment = Alignment.Top) {
                Column(Modifier.padding(top = 13.dp).width(34.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Box(Modifier.size(14.dp).clip(RoundedCornerShape(8.dp)).background(if (active) c.accent else c.default).border(2.dp, if (active) c.accent else c.border, RoundedCornerShape(8.dp)))
                    if (index != events.lastIndex) Spacer(Modifier.width(2.dp).height(44.dp).background(c.border))
                }
                Column(Modifier.weight(1f).padding(vertical = 9.dp, horizontal = 7.dp), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                    Text(event.title, fontWeight = if (active) FontWeight.SemiBold else FontWeight.Normal)
                    Text(event.description, style = MaterialTheme.typography.bodySmall, color = c.muted)
                }
            }
        }
    }
}

@Composable
fun SpanModelSelector(models: List<SpanAdvancedChoice>, selectedId: String, onSelect: (String) -> Unit, modifier: Modifier = Modifier) {
    var open by remember { mutableStateOf(false) }
    Box(modifier.fillMaxWidth()) {
        OutlinedButton({ open = true }, Modifier.fillMaxWidth().testTag("model-trigger"), shape = RoundedCornerShape(14.dp)) {
            Column(Modifier.weight(1f)) {
                Text(models.firstOrNull { it.id == selectedId }?.label ?: "Select model", fontWeight = FontWeight.SemiBold)
                Text("Choose a model", fontSize = 11.sp, color = SpanTheme.colors.muted)
            }
            Text("⌄", fontSize = 18.sp)
        }
        DropdownMenu(open, { open = false }, modifier = Modifier.widthIn(min = 245.dp)) {
            models.forEach { model ->
                DropdownMenuItem(text = { Column { Text(model.label, fontWeight = if (model.id == selectedId) FontWeight.Bold else FontWeight.Normal); model.description?.let { Text(it, fontSize = 12.sp, color = SpanTheme.colors.muted) } } },
                    enabled = model.enabled, onClick = { onSelect(model.id); open = false }, modifier = Modifier.testTag("model-${model.id}"))
            }
        }
    }
}

data class SpanAttachment(val id: String, val label: String, val detail: String? = null)
@Composable
fun SpanChatAttachments(attachments: List<SpanAttachment>, onAdd: () -> Unit, onRemove: (String) -> Unit, modifier: Modifier = Modifier) {
    val c = SpanTheme.colors
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        if (attachments.isNotEmpty()) Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            attachments.forEach { item ->
                Surface(shape = RoundedCornerShape(13.dp), color = c.secondary) {
                    Row(Modifier.padding(start = 13.dp, end = 4.dp, top = 4.dp, bottom = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.widthIn(max = 150.dp)) {
                            Text(item.label, fontWeight = FontWeight.Medium, maxLines = 1, overflow = TextOverflow.Ellipsis)
                            item.detail?.let { Text(it, color = c.muted, fontSize = 11.sp) }
                        }
                        TextButton({ onRemove(item.id) }, Modifier.testTag("attachment-remove-${item.id}")) { Text("Remove", color = c.muted, fontSize = 11.sp) }
                    }
                }
            }
        }
        OutlinedButton(onAdd, modifier = Modifier.testTag("attachment-add"), shape = RoundedCornerShape(14.dp)) { Text("+ Attach files") }
    }
}
