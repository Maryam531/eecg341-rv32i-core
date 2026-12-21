// Custom main used ONLY for the coverage build (obj_cov).
// Same as Verilator's generated main, plus a coverage write at the end.
#include <cstdlib>
#include <memory>
#include "Vtb_core.h"
#include "verilated.h"
#include "verilated_cov.h"

int main(int argc, char** argv) {
    const std::unique_ptr<VerilatedContext> contextp{new VerilatedContext};
    contextp->traceEverOn(true);
    contextp->commandArgs(argc, argv);
    const std::unique_ptr<Vtb_core> topp{new Vtb_core{contextp.get(), "TOP"}};
    while (!contextp->gotFinish()) {
        topp->eval();
        if (!topp->eventsPending()) break;
        contextp->time(topp->nextTimeSlot());
    }
    topp->final();
    const char* f = std::getenv("COV_FILE");
    contextp->coveragep()->write(f ? f : "logs/coverage.dat");
    return 0;
}
