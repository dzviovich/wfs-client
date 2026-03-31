(* WFSClient test setup *)

AppendTo[$Path, FileNameJoin[{DirectoryName[$TestFileName], "..", "src"}]];
Needs["WFSClient`"]

$TestWFSURL = "https://sdmdataaccess.sc.egov.usda.gov/Spatial/SDMWGS84Geographic.wfs";

$TestTypeName = "mapunitpoly";

$TestBBox = {-77.5, 38.0, -77.4, 38.1};
