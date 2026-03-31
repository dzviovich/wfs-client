# WFSFindFeatureTypes

## Usage

`WFSFindFeatureTypes[url, geoElements]` compute the GeoBoundingBox of geoElements and return the WFS feature types from url whose WGS84 bounding box intersects that region.

`WFSFindFeatureTypes[url, geoElements, opts]` find feature types with options.

## Details and Options

- `geoElements` can be a single geo element or a list: `GeoPosition`, `GeoPath`, `GeoPolygon`, `GeoDisk`, `GeoCircle`, `Entity`, etc.
- Returns a list of Associations with the same structure as `WFSGetCapabilities` feature types.
- Returns `$Failed` with a descriptive message on errors.

### Options

| Option | Default | Description |
|--------|---------|-------------|
| `"Padding"` | `None` | Expand the search bounding box (passed to `GeoBoundingBox`) |
| `"OverlapMode"` | `"Intersects"` | `"Intersects"` or `"Contains"` — how to test spatial overlap |

## Examples

### Basic Examples

Find feature types near a location in Virginia:

```wolfram
types = WFSFindFeatureTypes[
  "https://sdmdataaccess.sc.egov.usda.gov/Spatial/SDMWGS84Geographic.wfs",
  GeoPosition[{38.05, -77.45}]
]
Map[#["Name"] &, types]
```

### Scope

Use `"Contains"` mode to find only feature types that fully cover the query region:

```wolfram
WFSFindFeatureTypes[url, GeoPosition[{38.05, -77.45}], "OverlapMode" -> "Contains"]
```

Expand the search area with padding:

```wolfram
WFSFindFeatureTypes[url, GeoPosition[{38.05, -77.45}], "Padding" -> Quantity[50, "Kilometers"]]
```

### Possible Issues

- Feature types with global bounding boxes (e.g., -180 to 180) will match any query region in `"Intersects"` mode.

## See Also

`WFSGetCapabilities`, `WFSGetFeature`

## Related Guides

WFSClient Guide

## Keywords

WFS, feature types, discovery, spatial query, bounding box, overlap
