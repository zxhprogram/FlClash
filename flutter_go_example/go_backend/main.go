package main

import (
	"encoding/json"
	"fmt"
	"log"
	"net"
	"net/http"
	"net/rpc"
	"os"
	"sync"

	"github.com/google/uuid"
)

type Arithmetic struct {
	mu sync.Mutex
}

func (a *Arithmetic) Add(args *ArithmeticArgs, reply *int) error {
	*reply = args.A + args.B
	log.Printf("Go: Add(%d, %d) = %d\n", args.A, args.B, *reply)
	return nil
}

func (a *Arithmetic) Subtract(args *ArithmeticArgs, reply *int) error {
	*reply = args.A - args.B
	log.Printf("Go: Subtract(%d, %d) = %d\n", args.A, args.B, *reply)
	return nil
}

func (a *Arithmetic) Multiply(args *ArithmeticArgs, reply *int) error {
	*reply = args.A * args.B
	log.Printf("Go: Multiply(%d, %d) = %d\n", args.A, args.B, *reply)
	return nil
}

func (a *Arithmetic) Divide(args *ArithmeticArgs, reply *float64) error {
	if args.B == 0 {
		*reply = 0
		return fmt.Errorf("division by zero")
	}
	*reply = float64(args.A) / float64(args.B)
	log.Printf("Go: Divide(%d, %d) = %.2f\n", args.A, args.B, *reply)
	return nil
}

type StringArgs struct {
	A string
	B string
}

func (a *Arithmetic) Concat(args *StringArgs, reply *string) error {
	*reply = args.A + args.B
	log.Printf("Go: Concat(\"%s\", \"%s\") = \"%s\"\n", args.A, args.B, *reply)
	return nil
}

type User struct {
	ID   string
	Name string
	Age  int
}

type UserManager struct {
	mu    sync.Mutex
	users map[string]User
}

func NewUserManager() *UserManager {
	return &UserManager{
		users: make(map[string]User),
	}
}

func (um *UserManager) Create(args *User, reply *User) error {
	um.mu.Lock()
	defer um.mu.Unlock()

	args.ID = uuid.New().String()
	um.users[args.ID] = *args
	*reply = *args
	log.Printf("Go: Created user %s (ID: %s)\n", args.Name, args.ID)
	return nil
}

func (um *UserManager) Get(args *string, reply *User) error {
	um.mu.Lock()
	defer um.mu.Unlock()

	user, ok := um.users[*args]
	if !ok {
		return fmt.Errorf("user not found")
	}
	*reply = user
	return nil
}

func (um *UserManager) List(args *struct{}, reply *[]User) error {
	um.mu.Lock()
	defer um.mu.Unlock()

	users := make([]User, 0, len(um.users))
	for _, user := range um.users {
		users = append(users, user)
	}
	*reply = users
	log.Printf("Go: Listed %d users\n", len(users))
	return nil
}

func (um *UserManager) Delete(args *string, reply *bool) error {
	um.mu.Lock()
	defer um.mu.Unlock()

	if _, ok := um.users[*args]; !ok {
		*reply = false
		return fmt.Errorf("user not found")
	}
	delete(um.users, *args)
	*reply = true
	log.Printf("Go: Deleted user (ID: %s)\n", *args)
	return nil
}

type JSONRequest struct {
	Method string
	Args   interface{}
}

type JSONResponse struct {
	Success bool
	Result  interface{}
	Error   string
}

func (um *UserManager) HandleJSON(req *JSONRequest, reply *JSONResponse) error {
	switch req.Method {
	case "create":
		args, ok := req.Args.(map[string]interface{})
		if !ok {
			return fmt.Errorf("invalid args")
		}
		user := User{
			ID:   uuid.New().String(),
			Name: args["name"].(string),
			Age:  int(args["age"].(float64)),
		}
		um.mu.Lock()
		um.users[user.ID] = user
		um.mu.Unlock()
		reply.Success = true
		reply.Result = user
	case "list":
		um.mu.Lock()
		users := make([]User, 0, len(um.users))
		for _, u := range um.users {
			users = append(users, u)
		}
		um.mu.Unlock()
		reply.Success = true
		reply.Result = users
	default:
		return fmt.Errorf("unknown method: %s", req.Method)
	}
	return nil
}

type MethodHandler struct {
	arithmetic  *Arithmetic
	userManager *UserManager
}

func NewMethodHandler() *MethodHandler {
	return &MethodHandler{
		arithmetic:  &Arithmetic{},
		userManager: NewUserManager(),
	}
}

func (m *MethodHandler) Handle(method string, args interface{}) (interface{}, error) {
	switch method {
	case "add":
		a := args.(map[string]interface{})
		arithArgs := &ArithmeticArgs{
			A: int(a["a"].(float64)),
			B: int(a["b"].(float64)),
		}
		var reply int
		err := m.arithmetic.Add(arithArgs, &reply)
		return reply, err

	case "subtract":
		a := args.(map[string]interface{})
		arithArgs := &ArithmeticArgs{
			A: int(a["a"].(float64)),
			B: int(a["b"].(float64)),
		}
		var reply int
		err := m.arithmetic.Subtract(arithArgs, &reply)
		return reply, err

	case "multiply":
		a := args.(map[string]interface{})
		arithArgs := &ArithmeticArgs{
			A: int(a["a"].(float64)),
			B: int(a["b"].(float64)),
		}
		var reply int
		err := m.arithmetic.Multiply(arithArgs, &reply)
		return reply, err

	case "divide":
		a := args.(map[string]interface{})
		arithArgs := &ArithmeticArgs{
			A: int(a["a"].(float64)),
			B: int(a["b"].(float64)),
		}
		var reply float64
		err := m.arithmetic.Divide(arithArgs, &reply)
		return reply, err

	case "concat":
		a := args.(map[string]interface{})
		strArgs := &StringArgs{
			A: a["a"].(string),
			B: a["b"].(string),
		}
		var reply string
		err := m.arithmetic.Concat(strArgs, &reply)
		return reply, err

	case "createUser":
		a := args.(map[string]interface{})
		user := User{
			Name: a["name"].(string),
			Age:  int(a["age"].(float64)),
		}
		var reply User
		err := m.userManager.Create(&user, &reply)
		return reply, err

	case "listUsers":
		var reply []User
		err := m.userManager.List(&struct{}{}, &reply)
		return reply, err

	default:
		return nil, fmt.Errorf("unknown method: %s", method)
	}
}

type RPCServer struct {
	handler *MethodHandler
}

func NewRPCServer() *RPCServer {
	return &RPCServer{
		handler: NewMethodHandler(),
	}
}

func (s *RPCServer) Call(method string, args json.RawMessage) (interface{}, error) {
	var parsedArgs interface{}
	if len(args) > 0 {
		if err := json.Unmarshal(args, &parsedArgs); err != nil {
			return nil, err
		}
	}
	return s.handler.Handle(method, parsedArgs)
}

type RPCRequest struct {
	Method string          `json:"method"`
	Args   json.RawMessage `json:"args"`
}

type RPCReply struct {
	Success bool            `json:"success"`
	Result  json.RawMessage `json:"result,omitempty"`
	Error   string          `json:"error,omitempty"`
}

func HandleRPCRequest(conn net.Conn) {
	defer conn.Close()

	decoder := json.NewDecoder(conn)
	encoder := json.NewEncoder(conn)

	for {
		var req RPCRequest
		if err := decoder.Decode(&req); err != nil {
			log.Printf("Connection closed: %v\n", err)
			return
		}

		log.Printf("Received request: method=%s\n", req.Method)

		result, err := NewRPCServer().Call(req.Method, req.Args)
		reply := RPCReply{Success: true}

		if err != nil {
			reply.Success = false
			reply.Error = err.Error()
		} else {
			resultBytes, _ := json.Marshal(result)
			reply.Result = resultBytes
		}

		if err := encoder.Encode(reply); err != nil {
			log.Printf("Failed to send reply: %v\n", err)
			return
		}

		log.Printf("Sent reply: success=%v\n", reply.Success)
	}
}

type HTTPServer struct {
	handler *MethodHandler
}

func NewHTTPServer() *HTTPServer {
	return &HTTPServer{handler: NewMethodHandler()}
}

func (s *HTTPServer) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
		return
	}

	var req RPCRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "Invalid request", http.StatusBadRequest)
		return
	}

	result, err := s.handler.Handle(req.Method, nil)
	w.Header().Set("Content-Type", "application/json")

	if err != nil {
		json.NewEncoder(w).Encode(map[string]interface{}{
			"success": false,
			"error":   err.Error(),
		})
		return
	}

	json.NewEncoder(w).Encode(map[string]interface{}{
		"success": true,
		"result":  result,
	})
}

func startTCPServer(addr string) {
	listener, err := net.Listen("tcp", addr)
	if err != nil {
		log.Fatalf("Failed to start TCP server: %v", err)
	}
	log.Printf("TCP Server listening on %s\n", addr)

	for {
		conn, err := listener.Accept()
		if err != nil {
			log.Printf("Failed to accept connection: %v\n", err)
			continue
		}
		go HandleRPCRequest(conn)
	}
}

func startUnixServer(addr string) {
	if err := os.RemoveAll(addr); err != nil {
		log.Printf("Warning: failed to remove socket file: %v\n", err)
	}

	listener, err := net.Listen("unix", addr)
	if err != nil {
		log.Fatalf("Failed to start Unix server: %v", err)
	}
	log.Printf("Unix Server listening on %s\n", addr)

	for {
		conn, err := listener.Accept()
		if err != nil {
			log.Printf("Failed to accept connection: %v\n", err)
			continue
		}
		go HandleRPCRequest(conn)
	}
}

func startRPCServer(addr string) {
	rpc.Register(NewRPCServer())
	rpc.HandleHTTP()

	listener, err := net.Listen("tcp", addr)
	if err != nil {
		log.Fatalf("Failed to start RPC server: %v", err)
	}
	log.Printf("RPC Server listening on %s\n", addr)

	http.Serve(listener, nil)
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	protocol := os.Getenv("PROTOCOL")
	if protocol == "" {
		protocol = "tcp"
	}

	log.Printf("Starting server with protocol: %s\n", protocol)

	switch protocol {
	case "tcp":
		startTCPServer(":" + port)
	case "unix":
		startUnixServer("/tmp/flutter_go.sock")
	case "rpc":
		startRPCServer(":" + port)
	default:
		startTCPServer(":" + port)
	}
}
