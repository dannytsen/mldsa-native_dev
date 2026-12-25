(*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 *)

(* ========================================================================= *)
(* ML-DSA subroutine signatures for constant-time proofs (ppc64le).          *)
(* ========================================================================= *)

let subroutine_signatures = [
("mldsa_pointwise",
  ([(*args*)
     ("a", "int32_t[static 256]", (*is const?*)"false");
     ("b", "int32_t[static 256]", (*is const?*)"true");
     ("qdata", "int32_t[static 8]", (*is const?*)"true");
   ],
   "void",
   [(* input buffers *)
    ("a", "256"(* num elems *), 4(* elem bytesize *));
    ("b", "256"(* num elems *), 4(* elem bytesize *));
    ("qdata", "8"(* num elems *), 4(* elem bytesize *));
   ],
   [(* output buffers *)
    ("a", "256"(* num elems *), 4(* elem bytesize *));
   ],
   [(* temporary buffers *)
   ])
);
("mldsa_ntt",
  ([(*args*)
     ("r", "int32_t[static 256]", (*is const?*)"false");
     ("qdata", "int32_t[static 516]", (*is const?*)"true");
   ],
   "void",
   [(* input buffers *)
    ("r", "256"(* num elems *), 4(* elem bytesize *));
    ("qdata", "516"(* num elems *), 4(* elem bytesize *));
   ],
   [(* output buffers *)
    ("r", "256"(* num elems *), 4(* elem bytesize *));
   ],
   [(* temporary buffers *)
   ])
);
("mldsa_intt",
  ([(*args*)
     ("r", "int32_t[static 256]", (*is const?*)"false");
     ("qdata", "int32_t[static 516]", (*is const?*)"true");
   ],
   "void",
   [(* input buffers *)
    ("r", "256"(* num elems *), 4(* elem bytesize *));
    ("qdata", "516"(* num elems *), 4(* elem bytesize *));
   ],
   [(* output buffers *)
    ("r", "256"(* num elems *), 4(* elem bytesize *));
   ],
   [(* temporary buffers *)
   ])
);
("mldsa_pointwise_acc_l4",
  ([(*args*)
     ("c", "int32_t[static 256]", (*is const?*)"false");
     ("a", "int32_t[static 1024]", (*is const?*)"true");
     ("b", "int32_t[static 1024]", (*is const?*)"true");
     ("qdata", "int32_t[static 8]", (*is const?*)"true");
   ],
   "void",
   [(* input buffers *)
    ("a", "1024"(* num elems *), 4(* elem bytesize *));
    ("b", "1024"(* num elems *), 4(* elem bytesize *));
    ("qdata", "8"(* num elems *), 4(* elem bytesize *));
   ],
   [(* output buffers *)
    ("c", "256"(* num elems *), 4(* elem bytesize *));
   ],
   [(* temporary buffers *)
   ])
);
("mldsa_pointwise_acc_l5",
  ([(*args*)
     ("c", "int32_t[static 256]", (*is const?*)"false");
     ("a", "int32_t[static 1280]", (*is const?*)"true");
     ("b", "int32_t[static 1280]", (*is const?*)"true");
     ("qdata", "int32_t[static 8]", (*is const?*)"true");
   ],
   "void",
   [(* input buffers *)
    ("a", "1280"(* num elems *), 4(* elem bytesize *));
    ("b", "1280"(* num elems *), 4(* elem bytesize *));
    ("qdata", "8"(* num elems *), 4(* elem bytesize *));
   ],
   [(* output buffers *)
    ("c", "256"(* num elems *), 4(* elem bytesize *));
   ],
   [(* temporary buffers *)
   ])
);
("mldsa_pointwise_acc_l7",
  ([(*args*)
     ("c", "int32_t[static 256]", (*is const?*)"false");
     ("a", "int32_t[static 1792]", (*is const?*)"true");
     ("b", "int32_t[static 1792]", (*is const?*)"true");
     ("qdata", "int32_t[static 8]", (*is const?*)"true");
   ],
   "void",
   [(* input buffers *)
    ("a", "1792"(* num elems *), 4(* elem bytesize *));
    ("b", "1792"(* num elems *), 4(* elem bytesize *));
    ("qdata", "8"(* num elems *), 4(* elem bytesize *));
   ],
   [(* output buffers *)
    ("c", "256"(* num elems *), 4(* elem bytesize *));
   ],
   [(* temporary buffers *)
   ])
);
];;
