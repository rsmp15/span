package dev.span.ui

import org.junit.Assert.assertEquals
import org.junit.Test

class HeroMotionTimingTest {
    @Test fun reanimatedTimingCurveAndUnitMassSpringConversion(){
        assertEquals(.125f,SpanHeroTiming.Default.transform(.25f),.00001f)
        assertEquals(.5f,SpanHeroTiming.Default.transform(.5f),.00001f)
        assertEquals(.875f,SpanHeroTiming.Default.transform(.75f),.00001f)
        assertEquals(.875f,SpanHeroTiming.ratio(1600f,140f,4f),.00001f)
        assertEquals(1.1067972f,SpanHeroTiming.ratio(1000f,140f,4f),.00001f)
    }
}
