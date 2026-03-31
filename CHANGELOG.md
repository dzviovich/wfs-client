# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- `WFSGetCapabilities[url]` function to fetch and parse OGC WFS GetCapabilities XML into a structured Association with service metadata and feature type information
- `WFSGetFeature[url, typeName, bbox]` function to fetch GML vector features within a bounding box, parsing geometry into native Wolfram geo primitives (`Polygon`, `GeoPath`, `GeoPosition`)
- Options for `WFSGetFeature`: `"MaxFeatures"`, `"OutputFormat"`
- `WFSFindFeatureTypes[url, geoElements]` function to find WFS feature types whose WGS84 bounding box intersects or contains a geographic region
- Options for `WFSFindFeatureTypes`: `"Padding"` (expand search area), `"OverlapMode"` (`"Intersects"` or `"Contains"`)
- GML 2.x geometry parsing: MultiPolygon, MultiPoint, MultiLineString, Polygon, LineString, Point
- Namespace-agnostic XML parsing for compatibility across WFS server implementations
- Smart URL builder that handles base URLs with or without existing query parameters
- Error handling with descriptive messages for network failures, invalid inputs, and server error responses
- Test suite with 24 tests covering all three functions
