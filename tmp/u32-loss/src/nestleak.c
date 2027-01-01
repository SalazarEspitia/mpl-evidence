#include "nestleak.h"
void callOuter(Int32 n) {
  for (Int32 i = 0; i < n; i++)
    mlOuter(i);
}
void callInner(Int32 n) {
  for (Int32 i = 0; i < n; i++)
    mlInner(i);
}
