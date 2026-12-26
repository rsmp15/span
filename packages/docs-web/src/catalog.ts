// Source adapted from https://github.com/heroui-inc/heroui/blob/ce26c59bbf674e0c54ae48342c4068bc4c158d49/apps/docs/src/lib/components-catalog.ts
// Apache-2.0. Span changes: Retain upstream native category order and grouping; add five additional Span families; substitute local preview paths, remove Pro/CDN/server-only sources.
export interface CatalogItem { name: string; title: string; href: string; media: {light:string; dark:string}; }
export interface CatalogCategory {id:string; title:string; items:CatalogItem[];}
export interface ComponentsCatalog {categories:CatalogCategory[];}
export const catalog: ComponentsCatalog = {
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
    }
  ]
};
