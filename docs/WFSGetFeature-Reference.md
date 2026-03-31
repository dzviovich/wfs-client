# WFSGetFeature

## Usage

`WFSGetFeature[url, typeName, bbox]` fetch GML features of the given type name within bounding box `{west, south, east, north}` in EPSG:4326 coordinates. Return a list of Associations with keys `"Geometry"` and `"Properties"`.

`WFSGetFeature[url, typeName, bbox, opts]` fetch with options.

## Details and Options

- `typeName` is the WFS feature type name (e.g., `"mapunitpoly"`).
- `bbox` is `{west, south, east, north}` in EPSG:4326 (longitude/latitude) coordinates.
- Each returned Association contains:
  - `"Geometry"` — a Wolfram geo primitive (`Polygon` with `GeoPosition`, `GeoPath`, or `GeoPosition`)
  - `"Properties"` — an Association of attribute name-value pairs
- Returns an empty list `{}` if no features match the query.
- Returns `$Failed` with a descriptive message on errors.

### Options

| Option | Default | Description |
|--------|---------|-------------|
| `"MaxFeatures"` | `100` | Maximum number of features to return |
| `"OutputFormat"` | `"GML2"` | Server output format |

## Examples

### Basic Examples

Fetch soil polygons in a Virginia bounding box:

```wolfram
features = WFSGetFeature[
  "https://sdmdataaccess.sc.egov.usda.gov/Spatial/SDMWGS84Geographic.wfs",
  "mapunitpoly",
  {-77.5, 38.0, -77.4, 38.1},
  "MaxFeatures" -> 2
]
```

Access geometry and properties:

```wolfram
features[[1]]["Geometry"]
(* Polygon[GeoPosition[{{38.087815, -77.481029}, ...}]] *)

features[[1]]["Properties"]
(* <|"areasymbol" -> "VA033", "musym" -> "4A", "mukey" -> "121022", ...|> *)
```

### Scope

Fetch point features:

```wolfram
points = WFSGetFeature[url, "featpoint", {-77.5, 38.0, -77.4, 38.1}, "MaxFeatures" -> 5]
points[[1]]["Geometry"]
(* GeoPosition[{38.080478, -77.482155}] *)
```

### Possible Issues

- The `"OutputFormat"` default `"GML2"` works with USDA and MapServer-based servers. Other servers may require different format strings.
- Returns `$Failed` if the type name does not exist on the server.

## See Also

`WFSGetCapabilities`, `WFSFindFeatureTypes`

## Related Guides

WFSClient Guide

## Keywords

WFS, GetFeature, GML, geometry, polygon, point, line, vector, spatial query
