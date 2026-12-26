import React from 'react';
import {useLocalSearchParams, Stack} from 'expo-router';
import {SpanFrameworkTabs} from '../../../../components/component-presentation/SpanFrameworkTabs';
export default function SpanExtraRoute(){const {id}=useLocalSearchParams<{id:string}>();const componentId=Array.isArray(id)?id[0]:id??'button';return <><Stack.Screen options={{title:componentId.replace(/^motion-/,'').replace(/-/g,' ')}}/><SpanFrameworkTabs componentId={componentId}/></>;}
