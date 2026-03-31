(* WFSClient tests *)

(* --- Setup --- *)
Get[FileNameJoin[{DirectoryName[$TestFileName], "testInit.wl"}]]

(* ---- WFSGetCapabilities tests ---- *)

TestCreate[
  Module[{caps},
    caps = WFSGetCapabilities[$TestWFSURL];
    AssociationQ[caps]
  ],
  True,
  TestID -> "WFSClient-WFSGetCapabilities-returns-association"
]

TestCreate[
  Module[{caps},
    caps = WFSGetCapabilities[$TestWFSURL];
    Sort[Keys[caps]]
  ],
  Sort[{"ServiceTitle", "ServiceAbstract", "GetFeatureURL", "OutputFormats", "FeatureTypes"}],
  TestID -> "WFSClient-WFSGetCapabilities-has-expected-keys"
]

TestCreate[
  Module[{caps},
    caps = WFSGetCapabilities[$TestWFSURL];
    StringQ[caps["ServiceTitle"]] && StringLength[caps["ServiceTitle"]] > 0
  ],
  True,
  TestID -> "WFSClient-WFSGetCapabilities-service-title-nonempty"
]

TestCreate[
  Module[{caps},
    caps = WFSGetCapabilities[$TestWFSURL];
    Length[caps["FeatureTypes"]] >= 10
  ],
  True,
  TestID -> "WFSClient-WFSGetCapabilities-has-feature-types"
]

TestCreate[
  Module[{caps, ft},
    caps = WFSGetCapabilities[$TestWFSURL];
    ft = First[caps["FeatureTypes"]];
    Sort[Keys[ft]]
  ],
  Sort[{"Name", "Title", "Abstract", "DefaultSRS", "WGS84BoundingBox"}],
  TestID -> "WFSClient-WFSGetCapabilities-feature-type-keys"
]

TestCreate[
  Module[{caps},
    caps = WFSGetCapabilities[$TestWFSURL];
    MemberQ[Map[#["Name"] &, caps["FeatureTypes"]], "mapunitpoly"]
  ],
  True,
  TestID -> "WFSClient-WFSGetCapabilities-contains-mapunitpoly"
]

TestCreate[
  Module[{caps},
    caps = WFSGetCapabilities[$TestWFSURL];
    StringQ[caps["GetFeatureURL"]] && StringLength[caps["GetFeatureURL"]] > 0
  ],
  True,
  TestID -> "WFSClient-WFSGetCapabilities-has-getfeature-url"
]

TestCreate[
  Quiet[WFSGetCapabilities["https://nonexistent.invalid/wfs"]],
  $Failed,
  TestID -> "WFSClient-WFSGetCapabilities-invalid-url"
]

TestCreate[
  Quiet[WFSGetCapabilities[123]],
  $Failed,
  TestID -> "WFSClient-WFSGetCapabilities-non-string-arg"
]

(* ---- WFSGetFeature tests ---- *)

TestCreate[
  Module[{features},
    features = WFSGetFeature[$TestWFSURL, $TestTypeName, $TestBBox, "MaxFeatures" -> 2];
    ListQ[features] && Length[features] > 0
  ],
  True,
  TestID -> "WFSClient-WFSGetFeature-returns-nonempty-list"
]

TestCreate[
  Module[{features, f},
    features = WFSGetFeature[$TestWFSURL, $TestTypeName, $TestBBox, "MaxFeatures" -> 1];
    f = First[features];
    Sort[Keys[f]]
  ],
  Sort[{"Geometry", "Properties"}],
  TestID -> "WFSClient-WFSGetFeature-feature-has-geometry-and-properties"
]

TestCreate[
  Module[{features, f},
    features = WFSGetFeature[$TestWFSURL, $TestTypeName, $TestBBox, "MaxFeatures" -> 1];
    f = First[features];
    Head[f["Geometry"]]
  ],
  Polygon,
  TestID -> "WFSClient-WFSGetFeature-polygon-geometry-type"
]

TestCreate[
  Module[{features, f},
    features = WFSGetFeature[$TestWFSURL, $TestTypeName, $TestBBox, "MaxFeatures" -> 1];
    f = First[features];
    AssociationQ[f["Properties"]] && Length[f["Properties"]] > 0
  ],
  True,
  TestID -> "WFSClient-WFSGetFeature-has-properties"
]

TestCreate[
  Module[{features, f},
    features = WFSGetFeature[$TestWFSURL, $TestTypeName, $TestBBox, "MaxFeatures" -> 1];
    f = First[features];
    KeyExistsQ[f["Properties"], "mukey"]
  ],
  True,
  TestID -> "WFSClient-WFSGetFeature-has-mukey-property"
]

TestCreate[
  Module[{features},
    features = WFSGetFeature[$TestWFSURL, $TestTypeName, $TestBBox, "MaxFeatures" -> 3];
    Length[features] <= 3
  ],
  True,
  TestID -> "WFSClient-WFSGetFeature-respects-maxfeatures"
]

TestCreate[
  Module[{features},
    features = WFSGetFeature[$TestWFSURL, "featpoint", $TestBBox, "MaxFeatures" -> 1];
    If[Length[features] > 0,
      Head[First[features]["Geometry"]] === GeoPosition,
      True
    ]
  ],
  True,
  TestID -> "WFSClient-WFSGetFeature-point-geometry-type"
]

TestCreate[
  Quiet[WFSGetFeature[$TestWFSURL, "", $TestBBox]],
  $Failed,
  TestID -> "WFSClient-WFSGetFeature-empty-typename"
]

TestCreate[
  Quiet[WFSGetFeature[$TestWFSURL, $TestTypeName, {1, 2, 3}]],
  $Failed,
  TestID -> "WFSClient-WFSGetFeature-bad-bbox"
]

TestCreate[
  Quiet[WFSGetFeature[123, $TestTypeName, $TestBBox]],
  $Failed,
  TestID -> "WFSClient-WFSGetFeature-non-string-url"
]

(* ---- WFSFindFeatureTypes tests ---- *)

TestCreate[
  Module[{types},
    types = WFSFindFeatureTypes[$TestWFSURL, GeoPosition[{38.05, -77.45}]];
    ListQ[types] && Length[types] > 0
  ],
  True,
  TestID -> "WFSClient-WFSFindFeatureTypes-returns-nonempty-list"
]

TestCreate[
  Module[{types},
    types = WFSFindFeatureTypes[$TestWFSURL, GeoPosition[{38.05, -77.45}]];
    MemberQ[Map[#["Name"] &, types], "mapunitpoly"]
  ],
  True,
  TestID -> "WFSClient-WFSFindFeatureTypes-finds-mapunitpoly"
]

TestCreate[
  Module[{types},
    types = WFSFindFeatureTypes[$TestWFSURL, GeoPosition[{38.05, -77.45}], "OverlapMode" -> "Contains"];
    ListQ[types] && Length[types] > 0
  ],
  True,
  TestID -> "WFSClient-WFSFindFeatureTypes-contains-mode"
]

TestCreate[
  Quiet[WFSFindFeatureTypes[$TestWFSURL, GeoPosition[{38.05, -77.45}], "OverlapMode" -> "Invalid"]],
  $Failed,
  TestID -> "WFSClient-WFSFindFeatureTypes-bad-overlap-mode"
]

TestCreate[
  Quiet[WFSFindFeatureTypes[123]],
  $Failed,
  TestID -> "WFSClient-WFSFindFeatureTypes-non-string-url"
]
