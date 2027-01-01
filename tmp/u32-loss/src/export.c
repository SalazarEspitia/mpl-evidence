#include "export.h"
void callN(Int32 n) {
  for (Int32 i = 0; i < n; i++)
    mlCallback(i);
}
