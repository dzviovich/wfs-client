(* ::Package:: *)

BeginPackage["WFSClient`"]

(* --- Public symbol declarations --- *)

WFSGetCapabilities::usage = "WFSGetCapabilities[url] fetch WFS GetCapabilities from \
url and return an Association with keys \"ServiceTitle\", \"ServiceAbstract\", \
\"GetFeatureURL\", \"OutputFormats\", and \"FeatureTypes\"."

WFSGetFeature::usage = "WFSGetFeature[url, typeName, bbox] fetch GML features of \
the given type name within bounding box {west, south, east, north} in EPSG:4326 \
coordinates. Return a list of Associations with keys \"Geometry\" and \
\"Properties\".\n\
WFSGetFeature[url, typeName, bbox, opts] fetch with options \"MaxFeatures\" and \
\"OutputFormat\"."

WFSFindFeatureTypes::usage = "WFSFindFeatureTypes[url, geoElements] compute the \
GeoBoundingBox of geoElements and return the WFS feature types from url whose \
WGS84 bounding box intersects that region.\n\
WFSFindFeatureTypes[url, geoElements, opts] find feature types with options \
\"Padding\" and \"OverlapMode\"."

(* --- Error message templates --- *)

WFSGetCapabilities::fetchfail = "Failed to fetch capabilities from `1`.";
WFSGetCapabilities::parsefail = "Response from `1` is not valid WFS XML.";

WFSGetFeature::fetchfail = "Failed to fetch features from `1`.";
WFSGetFeature::parsefail = "Response from `1` is not valid GML XML.";
WFSGetFeature::badtype = "TypeName `1` not specified. Provide a non-empty String.";
WFSGetFeature::badbbox = "Expected bbox as {west, south, east, north}, got `1`.";

WFSFindFeatureTypes::capsfail = "Failed to retrieve capabilities from `1`.";
WFSFindFeatureTypes::bboxfail = "Could not compute GeoBoundingBox from the provided geo elements.";
WFSFindFeatureTypes::badmode = "\"OverlapMode\" must be \"Intersects\" or \"Contains\", got `1`.";

(* --- Options --- *)

Options[WFSGetFeature] = {
  "MaxFeatures" -> 100,
  "OutputFormat" -> "GML2"
};

Options[WFSFindFeatureTypes] = {
  "Padding" -> None,
  "OverlapMode" -> "Intersects"
};

(* --- Begin private context --- *)

Begin["`Private`"]

(* --- XML namespace helper --- *)

localName[{_String, name_String}] := name
localName[name_String] := name

(* --- URL builder --- *)

appendQueryParams[url_String, params_Association] :=
  Module[{base, query},
    query = StringRiffle[
      KeyValueMap[#1 <> "=" <> #2 &, params],
      "&"
    ];
    base = If[StringEndsQ[url, "?"], url,
      If[StringContainsQ[url, "?"], url <> "&", url <> "?"]
    ];
    base <> query
  ]

(* --- GML coordinate parsing --- *)

parseGMLCoordinates[coordString_String] :=
  Module[{pairs},
    pairs = StringSplit[StringTrim[coordString], Whitespace];
    Map[ToExpression /@ StringSplit[#, ","] &, pairs]
  ]

(* --- GML geometry parsers --- *)

parseGMLPoint[xml_XMLElement] :=
  Module[{coords},
    coords = First[Cases[xml,
      XMLElement[name_, _, {text_String}] /; localName[name] === "coordinates" :> text,
      Infinity], None];
    If[coords === None, Missing["Geometry"],
      GeoPosition[First[parseGMLCoordinates[coords]]]
    ]
  ]

parseGMLLineString[xml_XMLElement] :=
  Module[{coords},
    coords = First[Cases[xml,
      XMLElement[name_, _, {text_String}] /; localName[name] === "coordinates" :> text,
      Infinity], None];
    If[coords === None, Missing["Geometry"],
      GeoPath[GeoPosition[parseGMLCoordinates[coords]]]
    ]
  ]

parseGMLPolygon[xml_XMLElement] :=
  Module[{outerCoords, innerRings},
    outerCoords = First[Cases[xml,
      XMLElement[name1_, _, children1_] /; localName[name1] === "outerBoundaryIs" :>
        First[Cases[children1,
          XMLElement[name2_, _, children2_] /; localName[name2] === "LinearRing" :>
            First[Cases[children2,
              XMLElement[name3_, _, {text_String}] /; localName[name3] === "coordinates" :> text
            ], None],
          Infinity], None],
      Infinity], None];
    If[outerCoords === None, Missing["Geometry"],
      innerRings = Cases[xml,
        XMLElement[name1_, _, children1_] /; localName[name1] === "innerBoundaryIs" :>
          First[Cases[children1,
            XMLElement[name2_, _, children2_] /; localName[name2] === "LinearRing" :>
              First[Cases[children2,
                XMLElement[name3_, _, {text_String}] /; localName[name3] === "coordinates" :> text
              ], None],
            Infinity], None],
        Infinity];
      innerRings = DeleteCases[innerRings, None];
      If[Length[innerRings] === 0,
        Polygon[GeoPosition[parseGMLCoordinates[outerCoords]]],
        Polygon[{
          GeoPosition[parseGMLCoordinates[outerCoords]],
          Sequence @@ Map[GeoPosition[parseGMLCoordinates[#]] &, innerRings]
        }]
      ]
    ]
  ]

parseGMLMultiPoint[xml_XMLElement] :=
  Module[{points},
    points = Cases[xml,
      elem : XMLElement[name_, _, _] /; localName[name] === "Point" :>
        parseGMLPoint[elem],
      Infinity];
    If[Length[points] === 1, First[points], points]
  ]

parseGMLMultiLineString[xml_XMLElement] :=
  Module[{lines},
    lines = Cases[xml,
      elem : XMLElement[name_, _, _] /; localName[name] === "LineString" :>
        parseGMLLineString[elem],
      Infinity];
    If[Length[lines] === 1, First[lines], lines]
  ]

parseGMLMultiPolygon[xml_XMLElement] :=
  Module[{polys},
    polys = Cases[xml,
      elem : XMLElement[name_, _, _] /; localName[name] === "Polygon" :>
        parseGMLPolygon[elem],
      Infinity];
    If[Length[polys] === 1, First[polys], polys]
  ]

parseGMLGeometry[xml_XMLElement] :=
  Switch[localName[xml[[1]]],
    "MultiPolygon", parseGMLMultiPolygon[xml],
    "MultiPoint", parseGMLMultiPoint[xml],
    "MultiLineString", parseGMLMultiLineString[xml],
    "Polygon", parseGMLPolygon[xml],
    "LineString", parseGMLLineString[xml],
    "Point", parseGMLPoint[xml],
    _, Missing["Geometry"]
  ]

(* --- Feature member parsing --- *)

parseFeatureMember[xml_XMLElement] :=
  Module[{featureElem, children, geomElem, geometry, properties},
    featureElem = First[Cases[xml,
      elem : XMLElement[_, attrs_, _] /; MemberQ[Keys[attrs], "fid"] :> elem
    ], xml];
    children = featureElem[[3]];

    geomElem = First[Cases[children,
      elem : XMLElement[_, _, subchildren_List] /;
        AnyTrue[Cases[subchildren, XMLElement[name_, _, _] :> localName[name], {1}],
          MemberQ[{"MultiPolygon", "MultiPoint", "MultiLineString",
                    "Polygon", "LineString", "Point"}, #] &] :> elem
    ], None];

    geometry = If[geomElem === None,
      Missing["Geometry"],
      First[Cases[geomElem[[3]],
        elem : XMLElement[name_, _, _] /;
          MemberQ[{"MultiPolygon", "MultiPoint", "MultiLineString",
                    "Polygon", "LineString", "Point"}, localName[name]] :>
          parseGMLGeometry[elem]
      ], Missing["Geometry"]]
    ];

    properties = Association @@ Cases[children,
      XMLElement[name_, {}, {value_String}] /;
        !MemberQ[{"boundedBy"}, localName[name]] :>
        (localName[name] -> value)
    ];

    (* Remove geometry wrapper property from properties *)
    properties = KeyDrop[properties, Select[Keys[properties],
      MemberQ[{"multiPolygon", "multiPoint", "multiLine",
               "multiLineString", "geometry", "the_geom", "shape"}, #] &]];

    <|"Geometry" -> geometry, "Properties" -> properties|>
  ]

(* --- Capabilities parsing --- *)

parseFeatureType[XMLElement["FeatureType", _, children_List]] :=
  Module[{name, title, abstract, defaultSRS, bbox, lower, upper, lowerParts, upperParts},
    name = First[Cases[children, XMLElement["Name", {}, {n_String}] :> n], Missing["Name"]];
    title = First[Cases[children, XMLElement["Title", {}, {t_String}] :> t], Missing["Title"]];
    abstract = First[Cases[children, XMLElement["Abstract", {}, {a_String}] :> a], ""];
    defaultSRS = First[Cases[children, XMLElement["DefaultSRS", {}, {s_String}] :> s], ""];

    lower = First[Cases[children,
      XMLElement[name_, {"dimensions" -> _}, subchildren_] /;
        localName[name] === "WGS84BoundingBox" :>
        First[Cases[subchildren,
          XMLElement[lc_, {}, {text_String}] /; localName[lc] === "LowerCorner" :> text
        ], None],
      Infinity], None];
    upper = First[Cases[children,
      XMLElement[name_, {"dimensions" -> _}, subchildren_] /;
        localName[name] === "WGS84BoundingBox" :>
        First[Cases[subchildren,
          XMLElement[uc_, {}, {text_String}] /; localName[uc] === "UpperCorner" :> text
        ], None],
      Infinity], None];

    bbox = If[lower =!= None && upper =!= None,
      lowerParts = ToExpression /@ StringSplit[lower];
      upperParts = ToExpression /@ StringSplit[upper];
      <|"West" -> lowerParts[[1]], "South" -> lowerParts[[2]],
        "East" -> upperParts[[1]], "North" -> upperParts[[2]]|>,
      Missing["BoundingBox"]
    ];

    <|"Name" -> name, "Title" -> title, "Abstract" -> abstract,
      "DefaultSRS" -> defaultSRS, "WGS84BoundingBox" -> bbox|>
  ]

parseWFSCapabilitiesXML[xml_] :=
  Module[{serviceTitle, serviceAbstract, getFeatureURL, outputFormats,
          featureTypeElements, featureTypes},
    serviceTitle = First[Cases[xml,
      XMLElement[name_, _, children_] /; localName[name] === "ServiceIdentification" :>
        First[Cases[children,
          XMLElement[t_, {}, {text_String}] /; localName[t] === "Title" :> text
        ], ""],
      Infinity], ""];

    serviceAbstract = First[Cases[xml,
      XMLElement[name_, _, children_] /; localName[name] === "ServiceIdentification" :>
        First[Cases[children,
          XMLElement[a_, {}, {text_String}] /; localName[a] === "Abstract" :> text
        ], ""],
      Infinity], ""];

    getFeatureURL = First[Cases[xml,
      XMLElement[name_, {"name" -> "GetFeature"}, children_] /;
        localName[name] === "Operation" :>
        First[Cases[children,
          XMLElement[get_, attrs_, _] /; localName[get] === "Get" :>
            ({"http://www.w3.org/1999/xlink", "href"} /. attrs),
          Infinity], ""],
      Infinity], ""];

    outputFormats = Cases[xml,
      XMLElement[name_, {"name" -> "GetFeature"}, children_] /;
        localName[name] === "Operation" :>
        Cases[children,
          XMLElement[v_, {}, {text_String}] /; localName[v] === "Value" :> text,
          Infinity],
      Infinity] // Flatten;

    featureTypeElements = Cases[xml, XMLElement["FeatureType", {}, _], Infinity];
    featureTypes = Map[parseFeatureType, featureTypeElements];

    <|
      "ServiceTitle" -> serviceTitle,
      "ServiceAbstract" -> serviceAbstract,
      "GetFeatureURL" -> getFeatureURL,
      "OutputFormats" -> outputFormats,
      "FeatureTypes" -> featureTypes
    |>
  ]

(* --- Bounding box overlap tests --- *)

bboxIntersectsQ[
  {qWest_?NumericQ, qSouth_?NumericQ, qEast_?NumericQ, qNorth_?NumericQ},
  layerBBox_Association
] :=
  With[{
    lWest = layerBBox["West"], lEast = layerBBox["East"],
    lSouth = layerBBox["South"], lNorth = layerBBox["North"]
  },
    qWest <= lEast && qEast >= lWest && qSouth <= lNorth && qNorth >= lSouth
  ]

bboxContainsQ[
  {qWest_?NumericQ, qSouth_?NumericQ, qEast_?NumericQ, qNorth_?NumericQ},
  layerBBox_Association
] :=
  With[{
    lWest = layerBBox["West"], lEast = layerBBox["East"],
    lSouth = layerBBox["South"], lNorth = layerBBox["North"]
  },
    lWest <= qWest && lEast >= qEast && lSouth <= qSouth && lNorth >= qNorth
  ]

(* --- WFSGetCapabilities --- *)

WFSGetCapabilities[url_String] := Enclose[
  Module[{requestURL, xml},
    requestURL = appendQueryParams[url, <|
      "SERVICE" -> "WFS",
      "VERSION" -> "1.1.0",
      "REQUEST" -> "GetCapabilities"
    |>];
    xml = ConfirmBy[
      Import[HTTPRequest[requestURL], "XML"],
      MatchQ[XMLObject["Document"][__]],
      Message[WFSGetCapabilities::parsefail, url]
    ];
    parseWFSCapabilitiesXML[xml]
  ],
  Function[failure,
    Message[WFSGetCapabilities::fetchfail, url];
    $Failed
  ]
]

WFSGetCapabilities[other___] := (
  Message[WFSGetCapabilities::fetchfail, InputForm[{other}]];
  $Failed
)

(* --- WFSGetFeature --- *)

WFSGetFeature[url_String, typeName_String,
    bbox : {_?NumericQ, _?NumericQ, _?NumericQ, _?NumericQ},
    opts : OptionsPattern[]] :=
  Enclose[
    Module[{maxFeatures, outputFormat, bboxStr, requestURL, xml, members},
      maxFeatures = OptionValue["MaxFeatures"];
      outputFormat = OptionValue["OutputFormat"];

      bboxStr = StringRiffle[Map[ToString, bbox], ","];

      requestURL = appendQueryParams[url, <|
        "SERVICE" -> "WFS",
        "VERSION" -> "1.1.0",
        "REQUEST" -> "GetFeature",
        "TYPENAME" -> typeName,
        "BBOX" -> bboxStr,
        "MAXFEATURES" -> ToString[maxFeatures],
        "OUTPUTFORMAT" -> outputFormat
      |>];

      xml = ConfirmBy[
        Import[HTTPRequest[requestURL], "XML"],
        MatchQ[XMLObject["Document"][__]],
        Message[WFSGetFeature::parsefail, url]
      ];

      members = Cases[xml,
        elem : XMLElement[name_, _, _] /; localName[name] === "featureMember" :> elem,
        Infinity];

      Map[parseFeatureMember, members]
    ],
    Function[failure,
      Message[WFSGetFeature::fetchfail, url];
      $Failed
    ]
  ]

WFSGetFeature[_String, typeName_, _, OptionsPattern[]] /;
  !StringQ[typeName] || typeName === "" := (
  Message[WFSGetFeature::badtype, InputForm[typeName]];
  $Failed
)

WFSGetFeature[_String, _String, bbox_, OptionsPattern[]] := (
  Message[WFSGetFeature::badbbox, InputForm[bbox]];
  $Failed
)

WFSGetFeature[other___] := (
  Message[WFSGetFeature::fetchfail, InputForm[{other}]];
  $Failed
)

(* --- WFSFindFeatureTypes --- *)

WFSFindFeatureTypes[url_String, geoElements_List, opts : OptionsPattern[]] := Enclose[
  Module[{padding, overlapMode, geoBBox, sw, ne, queryBBox, caps, testFn},
    padding = OptionValue["Padding"];
    overlapMode = OptionValue["OverlapMode"];

    ConfirmBy[overlapMode, MatchQ["Intersects" | "Contains"],
      Message[WFSFindFeatureTypes::badmode, InputForm[overlapMode]]
    ];

    geoBBox = If[padding === None,
      GeoBoundingBox[geoElements],
      GeoBoundingBox[geoElements, padding]
    ];
    {sw, ne} = ConfirmBy[geoBBox,
      MatchQ[{_GeoPosition, _GeoPosition}],
      Message[WFSFindFeatureTypes::bboxfail]
    ];
    queryBBox = {sw[[1, 2]], sw[[1, 1]], ne[[1, 2]], ne[[1, 1]]};

    caps = ConfirmBy[WFSGetCapabilities[url],
      AssociationQ,
      Message[WFSFindFeatureTypes::capsfail, url]
    ];

    testFn = If[overlapMode === "Contains", bboxContainsQ, bboxIntersectsQ];

    Select[caps["FeatureTypes"],
      testFn[queryBBox, #["WGS84BoundingBox"]] &
    ]
  ],
  Function[failure, $Failed]
]

WFSFindFeatureTypes[url_String, geoElement_, opts : OptionsPattern[]] :=
  WFSFindFeatureTypes[url, {geoElement}, opts]

WFSFindFeatureTypes[other___] := (
  Message[WFSFindFeatureTypes::capsfail, InputForm[{other}]];
  $Failed
)

End[]

EndPackage[]
