# WFSClient Guide

## Guide Abstract

WFSClient provides functions for interacting with OGC Web Feature Service (WFS) servers from the Wolfram Language. It fetches vector feature data (polygons, lines, points) and parses GML geometry into native Wolfram geo primitives.

## Function Listings

### Capabilities and Discovery

| Function | Description |
|----------|-------------|
| `WFSGetCapabilities` | Fetch and parse WFS GetCapabilities metadata |
| `WFSFindFeatureTypes` | Find feature types whose extent overlaps a geographic region |

### Feature Retrieval

| Function | Description |
|----------|-------------|
| `WFSGetFeature` | Fetch vector features within a bounding box, returning geometry and properties |

## Related Guides

- OGC Web Feature Service specification (WFS 1.1.0)

## Related Links

- [USDA Soil Data Mart WFS](https://sdmdataaccess.sc.egov.usda.gov/Spatial/SDMWGS84Geographic.wfs)

## Keywords

WFS, Web Feature Service, OGC, GML, vector, geospatial, soil, USDA, SSURGO
