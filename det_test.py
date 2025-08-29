import grpc
import uuid
import random

# Import the generated classes
import facematch_pb2
import facematch_pb2_grpc

# --- Configuration ---
SERVER_ADDRESS = 'localhost:50051'
VECTOR_DIM = 512
# By using a fixed seed, the "random" vector will be the same every time.
DETERMINISTIC_SEED = 4123

def generate_deterministic_vector():
    """
    Generates the same 512d vector every time by seeding the random generator.
    """
    random.seed(DETERMINISTIC_SEED)
    return [random.uniform(0.0, 1.0) for _ in range(VECTOR_DIM)]

def run_deterministic_test():
    """
    Connects to the gRPC server, sends a single repeatable vector,
    and confirms that the job has been successfully queued.
    """
    print(f"Connecting to server at {SERVER_ADDRESS}...")
    
    with grpc.insecure_channel(SERVER_ADDRESS) as channel:
        stub = facematch_pb2_grpc.FaceMatchStub(channel)
        
        # 1. Generate a new, unique ID for this specific run
        query_id = f"deterministic-test-{uuid.uuid4()}"
        print(f"This run's unique ID: {query_id}")

        # 2. Create the query using the deterministic vector
        the_vector = generate_deterministic_vector()
        query_list = [
            facematch_pb2.Query(
                id=query_id, 
                vector=the_vector
            )
        ]

        # 3. Assemble and send the request
        request = facematch_pb2.BatchRequest(queries=query_list)
        print("Sending the deterministic 512d vector to the server...")
        
        try:
            # The server's response is now immediate, but a short timeout is good practice.
            response = stub.Search(request, timeout=10)
            
            # 4. Process the immediate EnqueueResponse from the server.
            # We no longer get the final calculation result here.
            print("\n--- SERVER RESPONSE ---")
            print("✅ Request successfully queued by the server.")
            print(f"   Server Message: '{response.message}'")
            print(f"   Assigned Job ID: {response.job_id}")
            print("-----------------------")
            print("\nNOTE: This script only confirms that the job was queued.")
            print("To verify the actual pass/fail result, you must now manually inspect")
            print(f"the JSON file '{response.job_id}.json' in the 'results_store' directory on the server.")
        
        except grpc.RpcError as e:
            print(f"❌ RPC failed with code '{e.code()}': {e.details()}")
            print("Please ensure the C++ server is running and accessible.")

if __name__ == '__main__':
    run_deterministic_test()