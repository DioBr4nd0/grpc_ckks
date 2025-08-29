#include "troy.h"
#include <iostream>
#include <vector>
#include <random>
#include "common.h"

int main() {
    try {
        if (!std::filesystem::exists(KEYS_PATH)) {
            throw std::runtime_error("Keys not found. Please run the key_service first.");
        }

        LMDBCipherStore store(LMDB_DIR);
        if (store.getCount() > 0) {
            std::cout << "✅ Database already contains " << store.getCount() << " vectors. Nothing to do." << std::endl;
            return 0;
        }

        std::cout << "Loading public key and context..." << std::endl;
        
        // --- START OF FINAL FIX ---
        // 1. Create context and tools on the CPU first.
        auto context = make_context();
        troy::CKKSEncoder encoder(context);

        // 2. Load the public key from file (it is created on the CPU).
        troy::PublicKey pk;
        std::ifstream ifs(KEYS_PATH, std::ios::binary);
        obj_load(ifs, pk, context);
        
        // 3. Now, move EVERYTHING to the GPU device.
        context->to_device_inplace();
        encoder.to_device_inplace();
        pk.to_device_inplace(); // This was the missing line.
        // --- END OF FINAL FIX ---
        
        // 4. Create the encryptor, which now uses the GPU-side context and key.
        troy::Encryptor encryptor(context);
        encryptor.set_public_key(pk);

        std::cout << "Ingesting " << NUM_VECTORS << " random vectors into LMDB..." << std::endl;
        std::mt19937_64 rng(42);
        std::normal_distribution<double> N01(0.0, 1.0);

        for (uint64_t j = 0; j < NUM_VECTORS; ++j) {
            std::vector<double> v(DIM);
            for (auto& x : v) x = N01(rng);
            l2_normalize(v);
            
            troy::Plaintext pt = encode_vec_512(encoder, context, v);
            troy::Ciphertext ct = encryptor.encrypt_asymmetric_new(pt);
            
            store.storeCiphertext(std::to_string(j), ct, context);
            
            if ((j + 1) % 1000 == 0) std::cout << "  ... " << j + 1 << "/" << NUM_VECTORS << " ingested." << std::endl;
        }
        store.setCount(NUM_VECTORS);
        std::cout << "✅ Ingestion complete." << std::endl;

    } catch (const std::exception& e) {
        std::cerr << "❌ ERROR: " << e.what() << std::endl;
        return 1;
    }
    return 0;
}