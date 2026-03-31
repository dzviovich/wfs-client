# WFSGetCapabilities

## Usage

`WFSGetCapabilities[url]` fetch WFS GetCapabilities from url and return an Association with service metadata and feature type information.

## Details and Options

- `url` is the base WFS endpoint URL (with or without existing query parameters).
- Returns an Association with keys:
  - `"ServiceTitle"` — service title string
  - `"ServiceAbstract"` — service description string
  - `"GetFeatureURL"` — endpoint URL for GetFeature requests
  - `"OutputFormats"` — list of supported output format strings
  - `"FeatureTypes"` — list of Associations, each with keys `"Name"`, `"Title"`, `"Abstract"`, `"DefaultSRS"`, `"WGS84BoundingBox"`
- The `"WGS84BoundingBox"` for each feature type is an Association with keys `"West"`, `"South"`, `"East"`, `"North"`.
- Returns `$Failed` with a descriptive message on network or parsing errors.

## Examples

### Basic Examples

Fetch capabilities from the USDA Soil Data Mart:

```wolfram
caps = WFSGetCapabilities["https://sdmdataaccess.sc.egov.usda.gov/Spatial/SDMWGS84Geographic.wfs"]
caps["ServiceTitle"]
(* "NRCS Soil Data Mart Data Access Web Feature Service WGS84" *)
```

### Scope

List all feature type names:

```wolfram
Map[#["Name"] &, caps["FeatureTypes"]]
(* {"mapunitpoly", "mapunitline", "mapunitpoint", ...} *)
```

### Possible Issues

- Returns `$Failed` if the URL is unreachable or returns non-XML content.
- URLs that already contain query parameters (e.g., `?SERVICE=WFS&VERSION=1.1.0`) are handled correctly.

## See Also

`WFSGetFeature`, `WFSFindFeatureTypes`

## Related Guides

WFSClient Guide

## Keywords

WFS, capabilities, metadata, feature types, OGC
