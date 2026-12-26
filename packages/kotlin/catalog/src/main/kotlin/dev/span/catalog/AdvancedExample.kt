package dev.span.catalog

import android.net.Uri
import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import dev.span.ui.*

val advancedComponentIds = listOf("autocomplete", "combo-box", "morph-tabs", "number-stepper", "progress-bar", "progress-circle",
    "date-picker", "flip-card", "timeline", "model-selector", "chat-attachment",
    "motion-parallax-carousel", "motion-stack-carousel", "motion-swipe-actions", "motion-draggable-card")
private val locations = listOf(
    SpanAdvancedChoice("us-ny", "New York", "United States"),
    SpanAdvancedChoice("us-tx", "Texas", "United States"),
    SpanAdvancedChoice("jp", "Tokyo", "Japan"),
    SpanAdvancedChoice("in", "Pune", "India"),
    SpanAdvancedChoice("nz", "Auckland", "New Zealand")
)
private val carouselCards = listOf(
    SpanCarouselCard("coast", "Coast", "01 · Discover", Color(0xFF146C89)),
    SpanCarouselCard("summit", "Summit", "02 · Explore", Color(0xFF7F55C5)),
    SpanCarouselCard("grove", "Grove", "03 · Unwind", Color(0xFF217765))
)
@Composable fun AdvancedExample(id: String) {
    var selected by rememberSaveable { mutableStateOf("") }
    var query by rememberSaveable { mutableStateOf("") }
    var number by rememberSaveable { mutableIntStateOf(2) }
    var progress by rememberSaveable { mutableFloatStateOf(.35f) }
    var flipped by rememberSaveable { mutableStateOf(false) }
    var date by rememberSaveable { mutableStateOf<Long?>(null) }
    var reset by rememberSaveable { mutableIntStateOf(0) }
    Column(Modifier.fillMaxWidth().testTag("advanced-scene"), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        when (id) {
            "autocomplete", "combo-box" -> {
                SpanAutocomplete(query, { query = it }, locations, { item -> query = item.label; selected = item.label },
                    label = if (id == "autocomplete") "Find a place" else "Destination",
                    allowCustom = id == "combo-box", onCustom = { query = it; selected = it })
                Feedback(if (selected.isEmpty()) "No selection" else "Selected: $selected")
            }
            "morph-tabs" -> {
                val tabs = listOf(SpanAdvancedChoice("day", "Day"), SpanAdvancedChoice("week", "Week"), SpanAdvancedChoice("month", "Month"))
                SpanMorphTabs(tabs, selected.ifBlank { "day" }, { selected = it })
                Feedback("View: ${selected.ifBlank { "day" }}")
            }
            "number-stepper" -> {
                SpanNumberStepper(number, { number = it }, range = 0..5)
                Feedback("Quantity: $number")
            }
            "progress-bar", "progress-circle" -> {
                SpanAdaptiveProgress(progress, circular = id == "progress-circle", label = "Upload")
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedButton({ progress = 0f }) { Text("Reset progress") }
                    Button({ progress = (progress + .2f).coerceAtMost(1f) }) { Text("Advance") }
                }
                Feedback("Progress: ${(progress * 100).toInt()}%")
            }
            "date-picker" -> {
                SpanDatePicker(date, { date = it }, label = "Choose date")
                Feedback(if (date == null) "No date selected" else "Date selected")
            }
            "flip-card" -> {
                SpanFlipCard(flipped, { flipped = !flipped }, front = {
                    Text("Review card", style = MaterialTheme.typography.headlineSmall)
                    Text("Tap to reveal the answer.")
                }, back = {
                    Text("Answer", style = MaterialTheme.typography.headlineSmall)
                    Text("Native Android · Compose")
                })
                Feedback(if (flipped) "Back" else "Front")
            }
            "timeline" -> {
                val events = listOf(
                    SpanTimelineEvent("ordered", "Order placed", "10:30 · Confirmed"),
                    SpanTimelineEvent("shipped", "Shipped", "12:45 · In transit"),
                    SpanTimelineEvent("delivered", "Delivered", "Expected tomorrow")
                )
                SpanTimeline(events, selected.ifBlank { "ordered" }, { selected = it })
                Feedback("Selected: ${selected.ifBlank { "ordered" }}")
            }
            "model-selector" -> {
                val models = listOf(SpanAdvancedChoice("fast", "Swift", "Fast answers"),
                    SpanAdvancedChoice("deep", "Depth", "Complex reasoning"),
                    SpanAdvancedChoice("creative", "Canvas", "Creative writing"))
                SpanModelSelector(models, selected.ifBlank { "fast" }, { selected = it })
                Feedback("Mode: ${selected.ifBlank { "fast" }}")
            }
            "chat-attachment" -> AttachmentsExample()
            "motion-parallax-carousel", "motion-stack-carousel" -> {
                SpanMotionCarousel(carouselCards, { selected = it }, stacked = id == "motion-stack-carousel")
                Feedback("Page: ${selected.ifBlank { "coast" }}")
            }
            "motion-swipe-actions" -> {
                SpanSwipeActions("Weekend notes", "Swipe left to reveal actions", { selected = "Saved" }, { selected = "Archived" })
                Feedback(selected.ifBlank { "No action" })
            }
            "motion-draggable-card" -> {
                SpanDraggableCard("Project card", "Press and drag", { x,y -> selected = "Dropped: ${(x*100).toInt()}, ${(y*100).toInt()}" }, resetToken = reset)
                OutlinedButton({ reset++; selected = "" }) { Text("Reset position") }
                Feedback(selected.ifBlank { "Not moved" })
            }
        }
    }
}
@Composable private fun Feedback(text: String) { Text(text, Modifier.testTag("advanced-feedback"), color = SpanTheme.colors.muted) }
@Composable private fun AttachmentsExample() {
    val context = LocalContext.current
    // A real local text file, created for the sample, plus the Android document chooser for real user files.
    val sample = remember(context) {
        val file = java.io.File(context.cacheDir, "Span-sample-note.txt")
        if (!file.exists()) file.writeText("Span attachment sample. This file stays on this device.")
        SpanAttachment("sample", file.name, "${file.length()} bytes")
    }
    var attachments by remember { mutableStateOf(listOf(sample)) }
    val picker = rememberLauncherForActivityResult(ActivityResultContracts.OpenMultipleDocuments()) { uris: List<Uri> ->
        attachments = (attachments + uris.mapNotNull { uri ->
            runCatching {
                context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)?.use { cursor ->
                    if (cursor.moveToFirst()) SpanAttachment(uri.toString(), cursor.getString(0) ?: "Attachment", if(cursor.isNull(1)) null else "${cursor.getLong(1)} bytes") else null
                } ?: SpanAttachment(uri.toString(), uri.lastPathSegment ?: "Attachment")
            }.getOrNull()
        }).distinctBy { it.id }
    }
    SpanChatAttachments(attachments, { picker.launch(arrayOf("*/*")) }, { id -> attachments = attachments.filterNot { it.id == id } })
    Feedback("${attachments.size} attachment(s)")
}
