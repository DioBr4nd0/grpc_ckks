#include "troy.h"
#include <iostream>
#include <fstream>
#include <filesystem>
#include "common.h"

int main() {
    try {
        std::filesystem::create_directories(BASE_DIR);

        if (std::filesystem::exists(KEYS_PATH)) {
            std::cout << "✅ Keys already exist at: " << KEYS_PATH << std::endl;
            return 0;
        }

        std::cout << "Generating new cryptographic keys..." << std::endl;
        
        auto context = make_context();
        
        KeyBundle kb;
        troy::KeyGenerator keygen(context);
        kb.sk = keygen.secret_key();
        kb.pk = keygen.create_public_key(false);
        kb.gk = keygen.create_galois_keys(false);
        kb.rk = keygen.create_relin_keys(false);

        std::ofstream ofs(KEYS_PATH, std::ios::binary);
        if (!ofs) throw std::runtime_error("Cannot write to " + KEYS_PATH);

        obj_save(ofs, kb.pk, context);
        obj_save(ofs, kb.sk, context);
        obj_save(ofs, kb.gk, context);
        obj_save(ofs, kb.rk, context);
        
        std::cout << "✅ Successfully generated and saved keys to: " << KEYS_PATH << std::endl;

    } catch (const std::exception& e) {
        std::cerr << "❌ ERROR: " << e.what() << std::endl;
        return 1;
    }
    return 0;
}