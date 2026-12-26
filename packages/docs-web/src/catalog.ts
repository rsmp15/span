// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/lib/components-catalog.ts
// Apache-2.0. Span changes: Retain upstream native category order and grouping; add five additional Span families; substitute local preview paths, remove Pro/CDN/server-only sources.
import catalogMetadata from "../../../catalog/components.json";
export interface CatalogItem { name: string; title: string; href: string; media?: {light:string; dark:string}; nativeOnly?: boolean; availableFrameworks?: ("flutter"|"swiftui"|"kotlin")[]; }
export interface CatalogCategory {id:string; title:string; items:CatalogItem[];}
export interface ComponentsCatalog {categories:CatalogCategory[];}
const baselineCatalog: ComponentsCatalog = {
  "categories": [
    {
      "id": "buttons",
      "title": "Buttons",
      "items": [
        {
          "name": "button",
          "title": "Button",
          "href": "?component=button",
          "media": {
            "light": "./previews/button-light.png",
            "dark": "./previews/button-dark.png"
          }
        },
        {
          "name": "close-button",
          "title": "Close Button",
          "href": "?component=close-button",
          "media": {
            "light": "./previews/close-button-light.png",
            "dark": "./previews/close-button-dark.png"
          }
        },
        {
          "name": "link-button",
          "title": "Link Button",
          "href": "?component=link-button",
          "media": {
            "light": "./previews/link-button-light.png",
            "dark": "./previews/link-button-dark.png"
          }
        }
      ]
    },
    {
      "id": "forms",
      "title": "Forms",
      "items": [
        {
          "name": "checkbox",
          "title": "Checkbox",
          "href": "?component=checkbox",
          "media": {
            "light": "./previews/checkbox-light.png",
            "dark": "./previews/checkbox-dark.png"
          }
        },
        {
          "name": "control-field",
          "title": "Control Field",
          "href": "?component=control-field",
          "media": {
            "light": "./previews/control-field-light.png",
            "dark": "./previews/control-field-dark.png"
          }
        },
        {
          "name": "description",
          "title": "Description",
          "href": "?component=description",
          "media": {
            "light": "./previews/description-light.png",
            "dark": "./previews/description-dark.png"
          }
        },
        {
          "name": "field-error",
          "title": "Field Error",
          "href": "?component=field-error",
          "media": {
            "light": "./previews/field-error-light.png",
            "dark": "./previews/field-error-dark.png"
          }
        },
        {
          "name": "input",
          "title": "Input",
          "href": "?component=input",
          "media": {
            "light": "./previews/input-light.png",
            "dark": "./previews/input-dark.png"
          }
        },
        {
          "name": "input-group",
          "title": "Input Group",
          "href": "?component=input-group",
          "media": {
            "light": "./previews/input-group-light.png",
            "dark": "./previews/input-group-dark.png"
          }
        },
        {
          "name": "input-otp",
          "title": "Input OTP",
          "href": "?component=input-otp",
          "media": {
            "light": "./previews/input-otp-light.png",
            "dark": "./previews/input-otp-dark.png"
          }
        },
        {
          "name": "label",
          "title": "Label",
          "href": "?component=label",
          "media": {
            "light": "./previews/label-light.png",
            "dark": "./previews/label-dark.png"
          }
        },
        {
          "name": "radio",
          "title": "Radio",
          "href": "?component=radio",
          "media": {
            "light": "./previews/radio-light.png",
            "dark": "./previews/radio-dark.png"
          }
        },
        {
          "name": "radio-group",
          "title": "Radio Group",
          "href": "?component=radio-group",
          "media": {
            "light": "./previews/radio-group-light.png",
            "dark": "./previews/radio-group-dark.png"
          }
        },
        {
          "name": "search-field",
          "title": "Search Field",
          "href": "?component=search-field",
          "media": {
            "light": "./previews/search-field-light.png",
            "dark": "./previews/search-field-dark.png"
          }
        },
        {
          "name": "select",
          "title": "Select",
          "href": "?component=select",
          "media": {
            "light": "./previews/select-light.png",
            "dark": "./previews/select-dark.png"
          }
        },
        {
          "name": "text-area",
          "title": "Text Area",
          "href": "?component=text-area",
          "media": {
            "light": "./previews/text-area-light.png",
            "dark": "./previews/text-area-dark.png"
          }
        },
        {
          "name": "text-field",
          "title": "Text Field",
          "href": "?component=text-field",
          "media": {
            "light": "./previews/text-field-light.png",
            "dark": "./previews/text-field-dark.png"
          }
        }
      ]
    },
    {
      "id": "navigation",
      "title": "Navigation",
      "items": [
        {
          "name": "accordion",
          "title": "Accordion",
          "href": "?component=accordion",
          "media": {
            "light": "./previews/accordion-light.png",
            "dark": "./previews/accordion-dark.png"
          }
        },
        {
          "name": "list-group",
          "title": "List Group",
          "href": "?component=list-group",
          "media": {
            "light": "./previews/list-group-light.png",
            "dark": "./previews/list-group-dark.png"
          }
        },
        {
          "name": "tabs",
          "title": "Tabs",
          "href": "?component=tabs",
          "media": {
            "light": "./previews/tabs-light.png",
            "dark": "./previews/tabs-dark.png"
          }
        }
      ]
    },
    {
      "id": "overlays",
      "title": "Overlays",
      "items": [
        {
          "name": "bottom-sheet",
          "title": "Bottom Sheet",
          "href": "?component=bottom-sheet",
          "media": {
            "light": "./previews/bottom-sheet-light.png",
            "dark": "./previews/bottom-sheet-dark.png"
          }
        },
        {
          "name": "dialog",
          "title": "Dialog",
          "href": "?component=dialog",
          "media": {
            "light": "./previews/dialog-light.png",
            "dark": "./previews/dialog-dark.png"
          }
        },
        {
          "name": "popover",
          "title": "Popover",
          "href": "?component=popover",
          "media": {
            "light": "./previews/popover-light.png",
            "dark": "./previews/popover-dark.png"
          }
        },
        {
          "name": "portal",
          "title": "Portal",
          "href": "?component=portal",
          "media": {
            "light": "./previews/portal-light.png",
            "dark": "./previews/portal-dark.png"
          }
        },
        {
          "name": "toast",
          "title": "Toast",
          "href": "?component=toast",
          "media": {
            "light": "./previews/toast-light.png",
            "dark": "./previews/toast-dark.png"
          }
        }
      ]
    },
    {
      "id": "collections",
      "title": "Collections",
      "items": [
        {
          "name": "menu",
          "title": "Menu",
          "href": "?component=menu",
          "media": {
            "light": "./previews/menu-light.png",
            "dark": "./previews/menu-dark.png"
          }
        },
        {
          "name": "sub-menu",
          "title": "Sub Menu",
          "href": "?component=sub-menu",
          "media": {
            "light": "./previews/sub-menu-light.png",
            "dark": "./previews/sub-menu-dark.png"
          }
        },
        {
          "name": "tag-group",
          "title": "Tag Group",
          "href": "?component=tag-group",
          "media": {
            "light": "./previews/tag-group-light.png",
            "dark": "./previews/tag-group-dark.png"
          }
        }
      ]
    },
    {
      "id": "controls",
      "title": "Controls",
      "items": [
        {
          "name": "slider",
          "title": "Slider",
          "href": "?component=slider",
          "media": {
            "light": "./previews/slider-light.png",
            "dark": "./previews/slider-dark.png"
          }
        },
        {
          "name": "switch",
          "title": "Switch",
          "href": "?component=switch",
          "media": {
            "light": "./previews/switch-light.png",
            "dark": "./previews/switch-dark.png"
          }
        }
      ]
    },
    {
      "id": "feedback",
      "title": "Feedback",
      "items": [
        {
          "name": "alert",
          "title": "Alert",
          "href": "?component=alert",
          "media": {
            "light": "./previews/alert-light.png",
            "dark": "./previews/alert-dark.png"
          }
        },
        {
          "name": "skeleton",
          "title": "Skeleton",
          "href": "?component=skeleton",
          "media": {
            "light": "./previews/skeleton-light.png",
            "dark": "./previews/skeleton-dark.png"
          }
        },
        {
          "name": "skeleton-group",
          "title": "Skeleton Group",
          "href": "?component=skeleton-group",
          "media": {
            "light": "./previews/skeleton-group-light.png",
            "dark": "./previews/skeleton-group-dark.png"
          }
        },
        {
          "name": "spinner",
          "title": "Spinner",
          "href": "?component=spinner",
          "media": {
            "light": "./previews/spinner-light.png",
            "dark": "./previews/spinner-dark.png"
          }
        }
      ]
    },
    {
      "id": "layout",
      "title": "Layout",
      "items": [
        {
          "name": "card",
          "title": "Card",
          "href": "?component=card",
          "media": {
            "light": "./previews/card-light.png",
            "dark": "./previews/card-dark.png"
          }
        },
        {
          "name": "glass-view",
          "title": "Glass View",
          "href": "?component=glass-view",
          "media": {
            "light": "./previews/glass-view-light.png",
            "dark": "./previews/glass-view-dark.png"
          }
        },
        {
          "name": "separator",
          "title": "Separator",
          "href": "?component=separator",
          "media": {
            "light": "./previews/separator-light.png",
            "dark": "./previews/separator-dark.png"
          }
        },
        {
          "name": "surface",
          "title": "Surface",
          "href": "?component=surface",
          "media": {
            "light": "./previews/surface-light.png",
            "dark": "./previews/surface-dark.png"
          }
        },
        {
          "name": "theme-background",
          "title": "Theme Background",
          "href": "?component=theme-background",
          "media": {
            "light": "./previews/theme-background-light.png",
            "dark": "./previews/theme-background-dark.png"
          }
        }
      ]
    },
    {
      "id": "media",
      "title": "Media",
      "items": [
        {
          "name": "avatar",
          "title": "Avatar",
          "href": "?component=avatar",
          "media": {
            "light": "./previews/avatar-light.png",
            "dark": "./previews/avatar-dark.png"
          }
        }
      ]
    },
    {
      "id": "typography",
      "title": "Typography",
      "items": [
        {
          "name": "text",
          "title": "Text",
          "href": "?component=text",
          "media": {
            "light": "./previews/text-light.png",
            "dark": "./previews/text-dark.png"
          }
        }
      ]
    },
    {
      "id": "data-display",
      "title": "Data Display",
      "items": [
        {
          "name": "chip",
          "title": "Chip",
          "href": "?component=chip",
          "media": {
            "light": "./previews/chip-light.png",
            "dark": "./previews/chip-dark.png"
          }
        }
      ]
    },
    {
      "id": "utilities",
      "title": "Utilities",
      "items": [
        {
          "name": "pressable-feedback",
          "title": "Pressable Feedback",
          "href": "?component=pressable-feedback",
          "media": {
            "light": "./previews/pressable-feedback-light.png",
            "dark": "./previews/pressable-feedback-dark.png"
          }
        },
        {
          "name": "scroll-shadow",
          "title": "Scroll Shadow",
          "href": "?component=scroll-shadow",
          "media": {
            "light": "./previews/scroll-shadow-light.png",
            "dark": "./previews/scroll-shadow-dark.png"
          }
        }
      ]
    },
    {
      "id": "motion-actions",
      "title": "Motion actions",
      "items": [
        {
          "name": "motion-add-to-cart",
          "title": "Motion Add To Cart",
          "href": "?component=motion-add-to-cart",
          "media": {
            "light": "./previews/motion-add-to-cart-light.png",
            "dark": "./previews/motion-add-to-cart-dark.png"
          }
        },
        {
          "name": "motion-bookmark-button",
          "title": "Motion Bookmark Button",
          "href": "?component=motion-bookmark-button",
          "media": {
            "light": "./previews/motion-bookmark-button-light.png",
            "dark": "./previews/motion-bookmark-button-dark.png"
          }
        },
        {
          "name": "motion-button",
          "title": "Motion Button",
          "href": "?component=motion-button",
          "media": {
            "light": "./previews/motion-button-light.png",
            "dark": "./previews/motion-button-dark.png"
          }
        },
        {
          "name": "motion-copy-button",
          "title": "Motion Copy Button",
          "href": "?component=motion-copy-button",
          "media": {
            "light": "./previews/motion-copy-button-light.png",
            "dark": "./previews/motion-copy-button-dark.png"
          }
        },
        {
          "name": "motion-follow-button",
          "title": "Motion Follow Button",
          "href": "?component=motion-follow-button",
          "media": {
            "light": "./previews/motion-follow-button-light.png",
            "dark": "./previews/motion-follow-button-dark.png"
          }
        },
        {
          "name": "motion-like-button",
          "title": "Motion Like Button",
          "href": "?component=motion-like-button",
          "media": {
            "light": "./previews/motion-like-button-light.png",
            "dark": "./previews/motion-like-button-dark.png"
          }
        },
        {
          "name": "motion-lock-toggle",
          "title": "Motion Lock Toggle",
          "href": "?component=motion-lock-toggle",
          "media": {
            "light": "./previews/motion-lock-toggle-light.png",
            "dark": "./previews/motion-lock-toggle-dark.png"
          }
        },
        {
          "name": "motion-mute-toggle",
          "title": "Motion Mute Toggle",
          "href": "?component=motion-mute-toggle",
          "media": {
            "light": "./previews/motion-mute-toggle-light.png",
            "dark": "./previews/motion-mute-toggle-dark.png"
          }
        },
        {
          "name": "motion-notification-bell",
          "title": "Motion Notification Bell",
          "href": "?component=motion-notification-bell",
          "media": {
            "light": "./previews/motion-notification-bell-light.png",
            "dark": "./previews/motion-notification-bell-dark.png"
          }
        },
        {
          "name": "motion-star-rating",
          "title": "Motion Star Rating",
          "href": "?component=motion-star-rating",
          "media": {
            "light": "./previews/motion-star-rating-light.png",
            "dark": "./previews/motion-star-rating-dark.png"
          }
        },
        {
          "name": "motion-upvote-button",
          "title": "Motion Upvote Button",
          "href": "?component=motion-upvote-button",
          "media": {
            "light": "./previews/motion-upvote-button-light.png",
            "dark": "./previews/motion-upvote-button-dark.png"
          }
        },
        {
          "name": "motion-slide-button",
          "title": "Motion Slide Button",
          "href": "?component=motion-slide-button",
          "media": {
            "light": "./previews/motion-slide-button-light.png",
            "dark": "./previews/motion-slide-button-dark.png"
          }
        },
        {
          "name": "motion-confetti",
          "title": "Motion Confetti",
          "href": "?component=motion-confetti",
          "media": {
            "light": "./previews/motion-confetti-light.png",
            "dark": "./previews/motion-confetti-dark.png"
          }
        }
      ]
    },
    {
      "id": "motion-fields",
      "title": "Motion fields",
      "items": [
        {
          "name": "motion-checkbox",
          "title": "Motion Checkbox",
          "href": "?component=motion-checkbox",
          "media": {
            "light": "./previews/motion-checkbox-light.png",
            "dark": "./previews/motion-checkbox-dark.png"
          }
        },
        {
          "name": "motion-color-picker",
          "title": "Motion Color Picker",
          "href": "?component=motion-color-picker",
          "media": {
            "light": "./previews/motion-color-picker-light.png",
            "dark": "./previews/motion-color-picker-dark.png"
          }
        },
        {
          "name": "motion-input",
          "title": "Motion Input",
          "href": "?component=motion-input",
          "media": {
            "light": "./previews/motion-input-light.png",
            "dark": "./previews/motion-input-dark.png"
          }
        },
        {
          "name": "motion-keypad",
          "title": "Motion Keypad",
          "href": "?component=motion-keypad",
          "media": {
            "light": "./previews/motion-keypad-light.png",
            "dark": "./previews/motion-keypad-dark.png"
          }
        },
        {
          "name": "motion-menu",
          "title": "Motion Menu",
          "href": "?component=motion-menu",
          "media": {
            "light": "./previews/motion-menu-light.png",
            "dark": "./previews/motion-menu-dark.png"
          }
        },
        {
          "name": "motion-multi-select",
          "title": "Motion Multi Select",
          "href": "?component=motion-multi-select",
          "media": {
            "light": "./previews/motion-multi-select-light.png",
            "dark": "./previews/motion-multi-select-dark.png"
          }
        },
        {
          "name": "motion-otp-input",
          "title": "Motion OTP Input",
          "href": "?component=motion-otp-input",
          "media": {
            "light": "./previews/motion-otp-input-light.png",
            "dark": "./previews/motion-otp-input-dark.png"
          }
        },
        {
          "name": "motion-radio",
          "title": "Motion Radio",
          "href": "?component=motion-radio",
          "media": {
            "light": "./previews/motion-radio-light.png",
            "dark": "./previews/motion-radio-dark.png"
          }
        },
        {
          "name": "motion-range-slider",
          "title": "Motion Range Slider",
          "href": "?component=motion-range-slider",
          "media": {
            "light": "./previews/motion-range-slider-light.png",
            "dark": "./previews/motion-range-slider-dark.png"
          }
        },
        {
          "name": "motion-select",
          "title": "Motion Select",
          "href": "?component=motion-select",
          "media": {
            "light": "./previews/motion-select-light.png",
            "dark": "./previews/motion-select-dark.png"
          }
        },
        {
          "name": "motion-switch",
          "title": "Motion Switch",
          "href": "?component=motion-switch",
          "media": {
            "light": "./previews/motion-switch-light.png",
            "dark": "./previews/motion-switch-dark.png"
          }
        },
        {
          "name": "motion-tabs",
          "title": "Motion Tabs",
          "href": "?component=motion-tabs",
          "media": {
            "light": "./previews/motion-tabs-light.png",
            "dark": "./previews/motion-tabs-dark.png"
          }
        },
        {
          "name": "motion-wheel-picker",
          "title": "Motion Wheel Picker",
          "href": "?component=motion-wheel-picker",
          "media": {
            "light": "./previews/motion-wheel-picker-light.png",
            "dark": "./previews/motion-wheel-picker-dark.png"
          }
        }
      ]
    },
    {
      "id": "motion-layouts",
      "title": "Motion layouts",
      "items": [
        {
          "name": "motion-avatar-group",
          "title": "Motion Avatar Group",
          "href": "?component=motion-avatar-group",
          "media": {
            "light": "./previews/motion-avatar-group-light.png",
            "dark": "./previews/motion-avatar-group-dark.png"
          }
        },
        {
          "name": "motion-before-after",
          "title": "Motion Before After",
          "href": "?component=motion-before-after",
          "media": {
            "light": "./previews/motion-before-after-light.png",
            "dark": "./previews/motion-before-after-dark.png"
          }
        },
        {
          "name": "motion-bottom-sheet",
          "title": "Motion Bottom Sheet",
          "href": "?component=motion-bottom-sheet",
          "media": {
            "light": "./previews/motion-bottom-sheet-light.png",
            "dark": "./previews/motion-bottom-sheet-dark.png"
          }
        },
        {
          "name": "motion-bouncy-accordion",
          "title": "Motion Bouncy Accordion",
          "href": "?component=motion-bouncy-accordion",
          "media": {
            "light": "./previews/motion-bouncy-accordion-light.png",
            "dark": "./previews/motion-bouncy-accordion-dark.png"
          }
        },
        {
          "name": "motion-card",
          "title": "Motion Card",
          "href": "?component=motion-card",
          "media": {
            "light": "./previews/motion-card-light.png",
            "dark": "./previews/motion-card-dark.png"
          }
        },
        {
          "name": "motion-expandable-control",
          "title": "Motion Expandable Control",
          "href": "?component=motion-expandable-control",
          "media": {
            "light": "./previews/motion-expandable-control-light.png",
            "dark": "./previews/motion-expandable-control-dark.png"
          }
        },
        {
          "name": "motion-image-viewer",
          "title": "Motion Image Viewer",
          "href": "?component=motion-image-viewer",
          "media": {
            "light": "./previews/motion-image-viewer-light.png",
            "dark": "./previews/motion-image-viewer-dark.png"
          }
        },
        {
          "name": "motion-morphing-modal",
          "title": "Motion Morphing Modal",
          "href": "?component=motion-morphing-modal",
          "media": {
            "light": "./previews/motion-morphing-modal-light.png",
            "dark": "./previews/motion-morphing-modal-dark.png"
          }
        },
        {
          "name": "motion-sortable-stack",
          "title": "Motion Sortable Stack",
          "href": "?component=motion-sortable-stack",
          "media": {
            "light": "./previews/motion-sortable-stack-light.png",
            "dark": "./previews/motion-sortable-stack-dark.png"
          }
        },
        {
          "name": "motion-swipe-deck",
          "title": "Motion Swipe Deck",
          "href": "?component=motion-swipe-deck",
          "media": {
            "light": "./previews/motion-swipe-deck-light.png",
            "dark": "./previews/motion-swipe-deck-dark.png"
          }
        },
        {
          "name": "motion-swipeable-list",
          "title": "Motion Swipeable List",
          "href": "?component=motion-swipeable-list",
          "media": {
            "light": "./previews/motion-swipeable-list-light.png",
            "dark": "./previews/motion-swipeable-list-dark.png"
          }
        }
      ]
    },
    {
      "id": "motion-data-and-effects",
      "title": "Motion data and effects",
      "items": [
        {
          "name": "motion-animated-badge",
          "title": "Motion Animated Badge",
          "href": "?component=motion-animated-badge",
          "media": {
            "light": "./previews/motion-animated-badge-light.png",
            "dark": "./previews/motion-animated-badge-dark.png"
          }
        },
        {
          "name": "motion-donut",
          "title": "Motion Donut",
          "href": "?component=motion-donut",
          "media": {
            "light": "./previews/motion-donut-light.png",
            "dark": "./previews/motion-donut-dark.png"
          }
        },
        {
          "name": "motion-line-chart",
          "title": "Motion Line Chart",
          "href": "?component=motion-line-chart",
          "media": {
            "light": "./previews/motion-line-chart-light.png",
            "dark": "./previews/motion-line-chart-dark.png"
          }
        },
        {
          "name": "motion-loader",
          "title": "Motion Loader",
          "href": "?component=motion-loader",
          "media": {
            "light": "./previews/motion-loader-light.png",
            "dark": "./previews/motion-loader-dark.png"
          }
        },
        {
          "name": "motion-loading-states",
          "title": "Motion Loading States",
          "href": "?component=motion-loading-states",
          "media": {
            "light": "./previews/motion-loading-states-light.png",
            "dark": "./previews/motion-loading-states-dark.png"
          }
        },
        {
          "name": "motion-number",
          "title": "Motion Number",
          "href": "?component=motion-number",
          "media": {
            "light": "./previews/motion-number-light.png",
            "dark": "./previews/motion-number-dark.png"
          }
        },
        {
          "name": "motion-sparkline",
          "title": "Motion Sparkline",
          "href": "?component=motion-sparkline",
          "media": {
            "light": "./previews/motion-sparkline-light.png",
            "dark": "./previews/motion-sparkline-dark.png"
          }
        },
        {
          "name": "motion-text-animation",
          "title": "Motion Text Animation",
          "href": "?component=motion-text-animation",
          "media": {
            "light": "./previews/motion-text-animation-light.png",
            "dark": "./previews/motion-text-animation-dark.png"
          }
        },
        {
          "name": "motion-voice-orb",
          "title": "Motion Voice Orb",
          "href": "?component=motion-voice-orb",
          "media": {
            "light": "./previews/motion-voice-orb-light.png",
            "dark": "./previews/motion-voice-orb-dark.png"
          }
        }
      ]
    },
    {
      "id": "motion-agents-and-feedback",
      "title": "Motion agents and feedback",
      "items": [
        {
          "name": "motion-agent-activity",
          "title": "Motion Agent Activity",
          "href": "?component=motion-agent-activity",
          "media": {
            "light": "./previews/motion-agent-activity-light.png",
            "dark": "./previews/motion-agent-activity-dark.png"
          }
        },
        {
          "name": "motion-alert",
          "title": "Motion Alert",
          "href": "?component=motion-alert",
          "media": {
            "light": "./previews/motion-alert-light.png",
            "dark": "./previews/motion-alert-dark.png"
          }
        },
        {
          "name": "motion-approval-card",
          "title": "Motion Approval Card",
          "href": "?component=motion-approval-card",
          "media": {
            "light": "./previews/motion-approval-card-light.png",
            "dark": "./previews/motion-approval-card-dark.png"
          }
        },
        {
          "name": "motion-citations",
          "title": "Motion Citations",
          "href": "?component=motion-citations",
          "media": {
            "light": "./previews/motion-citations-light.png",
            "dark": "./previews/motion-citations-dark.png"
          }
        },
        {
          "name": "motion-code-block",
          "title": "Motion Code Block",
          "href": "?component=motion-code-block",
          "media": {
            "light": "./previews/motion-code-block-light.png",
            "dark": "./previews/motion-code-block-dark.png"
          }
        },
        {
          "name": "motion-file-diff",
          "title": "Motion File Diff",
          "href": "?component=motion-file-diff",
          "media": {
            "light": "./previews/motion-file-diff-light.png",
            "dark": "./previews/motion-file-diff-dark.png"
          }
        },
        {
          "name": "motion-image-generation",
          "title": "Motion Image Generation",
          "href": "?component=motion-image-generation",
          "media": {
            "light": "./previews/motion-image-generation-light.png",
            "dark": "./previews/motion-image-generation-dark.png"
          }
        },
        {
          "name": "motion-message",
          "title": "Motion Message",
          "href": "?component=motion-message",
          "media": {
            "light": "./previews/motion-message-light.png",
            "dark": "./previews/motion-message-dark.png"
          }
        },
        {
          "name": "motion-message-bubble",
          "title": "Motion Message Bubble",
          "href": "?component=motion-message-bubble",
          "media": {
            "light": "./previews/motion-message-bubble-light.png",
            "dark": "./previews/motion-message-bubble-dark.png"
          }
        },
        {
          "name": "motion-message-scroller",
          "title": "Motion Message Scroller",
          "href": "?component=motion-message-scroller",
          "media": {
            "light": "./previews/motion-message-scroller-light.png",
            "dark": "./previews/motion-message-scroller-dark.png"
          }
        },
        {
          "name": "motion-prompt-input",
          "title": "Motion Prompt Input",
          "href": "?component=motion-prompt-input",
          "media": {
            "light": "./previews/motion-prompt-input-light.png",
            "dark": "./previews/motion-prompt-input-dark.png"
          }
        },
        {
          "name": "motion-streaming-response",
          "title": "Motion Streaming Response",
          "href": "?component=motion-streaming-response",
          "media": {
            "light": "./previews/motion-streaming-response-light.png",
            "dark": "./previews/motion-streaming-response-dark.png"
          }
        },
        {
          "name": "motion-toast",
          "title": "Motion Toast",
          "href": "?component=motion-toast",
          "media": {
            "light": "./previews/motion-toast-light.png",
            "dark": "./previews/motion-toast-dark.png"
          }
        },
        {
          "name": "motion-todo-list",
          "title": "Motion Todo List",
          "href": "?component=motion-todo-list",
          "media": {
            "light": "./previews/motion-todo-list-light.png",
            "dark": "./previews/motion-todo-list-dark.png"
          }
        },
        {
          "name": "motion-tool-approval",
          "title": "Motion Tool Approval",
          "href": "?component=motion-tool-approval",
          "media": {
            "light": "./previews/motion-tool-approval-light.png",
            "dark": "./previews/motion-tool-approval-dark.png"
          }
        },
        {
          "name": "motion-tool-result",
          "title": "Motion Tool Result",
          "href": "?component=motion-tool-result",
          "media": {
            "light": "./previews/motion-tool-result-light.png",
            "dark": "./previews/motion-tool-result-dark.png"
          }
        }
      ]
    }
  ]
};

type NativeCatalogRecord={id:string;title?:string;family:string;flutter?:string;swiftui?:string;kotlin?:string};
const metadata=catalogMetadata.components as NativeCatalogRecord[];
const additions = [
  {id:"glass",title:"Liquid Glass"},
  {id:"advanced",title:"Advanced components"},
].map(category=>({...category,items:metadata.filter(record=>record.family===category.id).map(record=>({
  name:record.id,title:record.title??record.id.split("-").map(word=>word.charAt(0).toUpperCase()+word.slice(1)).join(" "),
  href:"?component="+record.id,nativeOnly:true,
  availableFrameworks:(["flutter","swiftui","kotlin"] as const).filter(framework=>Boolean(record[framework])),
}))})).filter(category=>category.items.length>0);
export const catalog:ComponentsCatalog={categories:[...baselineCatalog.categories,...additions]};
export const catalogCount=catalog.categories.reduce((count,category)=>count+category.items.length,0);
