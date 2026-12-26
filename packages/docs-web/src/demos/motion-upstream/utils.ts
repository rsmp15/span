// MIT Copyright (c) 2026 Saurabh Chauhan. Source: https://github.com/starc007/ui-components/blob/0820a358bf817735809e2574f9477344df14665a/lib/utils.ts
import { clsx, type ClassValue } from "clsx"
import { twMerge } from "tailwind-merge"

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs))
}
