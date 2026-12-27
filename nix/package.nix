
{
  lib,
  python313,
  python313Packages,
  fetchPypi,
}:

let
  py = python313Packages;

  vegaml = py.buildPythonPackage {
    pname = "vegaml";
    version = "0.20.8";
    format = "pyproject";

    src = fetchPypi {
      pname = "vegaml";
      version = "0.20.8";
      sha256 = "896989685d295548c0b93242311ecf66a689ed0ea94529495f37cfd5789a6ba8";
    };

    nativeBuildInputs = [ py.setuptools ];
    propagatedBuildInputs = with py; [
      torch
      transformers
      safetensors
      huggingface-hub
      numpy
      cryptography
    ];

    doCheck = false;
    pythonImportsCheck = [ "vegaml" ];

    meta = {
      description = "Typed decision engine built on frozen language models";
      homepage = "https://github.com/NandhaKishorM/vegaml";
      license = lib.licenses.asl20;
    };
  };

  laya = py.buildPythonPackage {
    pname = "laya";
    version = "0.6.0";
    format = "pyproject";

    src = fetchPypi {
      pname = "laya";
      version = "0.6.0";
      sha256 = "e2f57f066cb044e9ecaa48d0be610571d3b58b55143273ed1a39152790e6d825";
    };

    nativeBuildInputs = [ py.setuptools ];
    propagatedBuildInputs = with py; [
      torch
      transformers
      safetensors
      huggingface-hub
      numpy
      cryptography
      vegaml
      fastapi
      uvicorn
      python-multipart
      pillow
      torchvision
    ];

    doCheck = false;
    pythonImportsCheck = [
      "laya"
      "laya.serve"
      "PIL"
      "torchvision"
    ];

    meta = {
      description = "Non-autoregressive typed decision engine";
      homepage = "https://github.com/NandhaKishorM/laya";
      license = lib.licenses.asl20;
    };
  };

  pythonEnv = python313.withPackages (_: [ laya ]);
in
{
  inherit laya;
  laya-serve = pythonEnv;
}
