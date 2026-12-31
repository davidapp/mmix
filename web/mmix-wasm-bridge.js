// Browser WebAssembly bridge for MMIX Studio (active when running outside native desktop shell).
(function() {
  "use strict";
  if (window.mmixBridge && typeof window.mmixBridge.invoke === "function") return;

  var modPromise = null;
  function getModule() {
    if (!modPromise) {
      if (typeof window.createMmixModule !== "function") {
        return Promise.reject(
          new Error("WASM module not built. Run: emcmake cmake -B build-wasm -DMMIX_BUILD_WASM=ON && cmake --build build-wasm")
        );
      }
      modPromise = window.createMmixModule();
    }
    return modPromise;
  }

  function downloadBlob(name, blob) {
    var url = URL.createObjectURL(blob);
    var a = document.createElement("a");
    a.href = url;
    a.download = name;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    setTimeout(function() { URL.revokeObjectURL(url); }, 1000);
  }

  window.mmixBridge = {
    invoke: async function(method, params) {
      params = params || {};
      if (method === "win.chrome") return JSON.stringify({ native: true });
      if (method === "win.ready" || method === "win.drag" || method === "win.min" || method === "win.max" || method === "win.close") {
        return "{}";
      }
      if (method === "app.openUrl" && params.url) {
        window.open(params.url, "_blank", "noopener,noreferrer");
        return "{}";
      }
      if (method === "mm.exportFile") {
        var code = params.code || "";
        downloadBlob("program.mms", new Blob([code], { type: "text/plain;charset=utf-8" }));
        return JSON.stringify({ cancelled: false, ok: true, bytes: code.length });
      }

      var mod = await getModule();
      if (method === "mm.exportMmo") {
        var b64 = mod.ccall("mmix_export_mmo_b64", "string", [], []);
        if (!b64) throw new Error("Assemble a valid program before exporting .mmo");
        var bin = atob(b64);
        var arr = new Uint8Array(bin.length);
        for (var i = 0; i < bin.length; ++i) arr[i] = bin.charCodeAt(i);
        downloadBlob("program.mmo", new Blob([arr], { type: "application/octet-stream" }));
        return JSON.stringify({ cancelled: false, ok: true, bytes: arr.length });
      }
      if (method === "mm.openFile") {
        return await new Promise(function(resolve) {
          var inp = document.createElement("input");
          inp.type = "file";
          inp.accept = ".mms,.mmo,.mmix,.txt";
          inp.onchange = function() {
            var file = inp.files && inp.files[0];
            if (!file) { resolve(JSON.stringify({ cancelled: true })); return; }
            var reader = new FileReader();
            reader.onload = function() {
              var bytes = new Uint8Array(reader.result);
              if (bytes.length >= 12 && bytes[0] === 0x98 && bytes[1] === 0x09 && bytes[2] === 0x01) {
                var s = "";
                for (var k = 0; k < bytes.length; ++k) s += String.fromCharCode(bytes[k]);
                var st = mod.ccall("mmix_load_mmo_b64", "string", ["string"], [btoa(s)]);
                resolve(JSON.stringify({ cancelled: false, state: JSON.parse(st) }));
              } else {
                var txt = new TextDecoder("utf-8").decode(bytes);
                var st2 = mod.ccall("mmix_rpc_call", "string", ["string", "string"], ["mm.assemble", JSON.stringify({ code: txt, keepBreakpoints: false })]);
                resolve(JSON.stringify({ cancelled: false, state: JSON.parse(st2) }));
              }
            };
            reader.readAsArrayBuffer(file);
          };
          inp.click();
        });
      }

      var raw = mod.ccall("mmix_rpc_call", "string", ["string", "string"], [method, JSON.stringify(params)]);
      try {
        var parsed = JSON.parse(raw);
        if (parsed && parsed.__rpcError) throw new Error(parsed.__rpcError);
      } catch (e) {
        if (e instanceof Error && e.message && raw.indexOf("__rpcError") >= 0) throw e;
      }
      return raw;
    }
  };
})();
