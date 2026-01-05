package main

import (
	"crypto/rand"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/gorilla/mux"
	"github.com/skip2/go-qrcode"
)

const (
	PORT = ":8080"
)

type Server struct {
	pcFolderPath string
	router       *mux.Router
}

type ConnectionInfo struct {
	IP       string `json:"ip"`
	Port     string `json:"port"`
	DeviceID string `json:"deviceId"`
}

type FileInfo struct {
	Name     string `json:"name"`
	Size     int64  `json:"size"`
	IsDir    bool   `json:"isDir"`
	Modified string `json:"modified"`
}

type TransferRequest struct {
	Files []string `json:"files"`
	Mode  string   `json:"mode"` // "pc_to_phone", "phone_to_pc", "bidirectional"
}

func main() {
	// Get PC folder path
	homeDir, err := os.UserHomeDir()
	if err != nil {
		log.Fatal("Failed to get home directory:", err)
	}

	pcFolderPath := filepath.Join(homeDir, "Documents", "EasySharePC")
	
	// Create PC folder if it doesn't exist
	if err := os.MkdirAll(pcFolderPath, 0755); err != nil {
		log.Fatal("Failed to create PC folder:", err)
	}

	server := &Server{
		pcFolderPath: pcFolderPath,
		router:       mux.NewRouter(),
	}

	server.setupRoutes()

	// Get local IP address
	localIP := getLocalIP()
	if localIP == "" {
		log.Fatal("Failed to get local IP address")
	}

	// Generate connection info
	connInfo := ConnectionInfo{
		IP:       localIP,
		Port:     strings.TrimPrefix(PORT, ":"),
		DeviceID: generateDeviceID(),
	}

	// Generate QR code
	qrData, _ := json.Marshal(connInfo)
	qrCode, err := qrcode.New(string(qrData), qrcode.Medium)
	if err != nil {
		log.Printf("Warning: Failed to generate QR code: %v", err)
	} else {
		fmt.Println("\n=== EasyShare Server Started ===")
		fmt.Printf("PC Folder: %s\n", pcFolderPath)
		fmt.Printf("Server URL: http://%s%s\n", localIP, PORT)
		fmt.Printf("Device ID: %s\n", connInfo.DeviceID)
		fmt.Println("\nQR Code (ASCII):")
		fmt.Println(qrCode.ToSmallString(false))
		fmt.Println("\nConnection Info (JSON):")
		fmt.Println(string(qrData))
	}

	log.Printf("Server starting on %s%s", localIP, PORT)
	log.Fatal(http.ListenAndServe(PORT, server.router))
}

func (s *Server) setupRoutes() {
	s.router.HandleFunc("/api/info", s.getConnectionInfo).Methods("GET")
	s.router.HandleFunc("/api/files/list", s.listFiles).Methods("GET")
	s.router.HandleFunc("/api/files/upload", s.uploadFile).Methods("POST")
	s.router.HandleFunc("/api/files/download", s.downloadFile).Methods("GET")
	s.router.HandleFunc("/api/files/transfer", s.transferFiles).Methods("POST")
	s.router.HandleFunc("/api/scan", s.scanDevices).Methods("GET")
	s.router.Use(corsMiddleware)
}

func corsMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type")

		if r.Method == "OPTIONS" {
			w.WriteHeader(http.StatusOK)
			return
		}

		next.ServeHTTP(w, r)
	})
}

func (s *Server) getConnectionInfo(w http.ResponseWriter, r *http.Request) {
	localIP := getLocalIP()
	connInfo := ConnectionInfo{
		IP:       localIP,
		Port:     strings.TrimPrefix(PORT, ":"),
		DeviceID: generateDeviceID(),
	}
	json.NewEncoder(w).Encode(connInfo)
}

func (s *Server) listFiles(w http.ResponseWriter, r *http.Request) {
	folder := r.URL.Query().Get("folder")
	if folder == "" {
		folder = s.pcFolderPath
	}

	files, err := getFilesInFolder(folder)
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}

	json.NewEncoder(w).Encode(files)
}

func (s *Server) uploadFile(w http.ResponseWriter, r *http.Request) {
	// Parse multipart form
	err := r.ParseMultipartForm(100 << 20) // 100 MB max
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}

	file, handler, err := r.FormFile("file")
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}
	defer file.Close()

	// Create file in PC folder
	dstPath := filepath.Join(s.pcFolderPath, handler.Filename)
	dst, err := os.Create(dstPath)
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	defer dst.Close()

	// Copy file
	_, err = io.Copy(dst, file)
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}

	w.WriteHeader(http.StatusOK)
	json.NewEncoder(w).Encode(map[string]string{"status": "success", "file": handler.Filename})
}

func (s *Server) downloadFile(w http.ResponseWriter, r *http.Request) {
	filename := r.URL.Query().Get("file")
	if filename == "" {
		http.Error(w, "filename required", http.StatusBadRequest)
		return
	}

	filePath := filepath.Join(s.pcFolderPath, filename)
	
	// Security: prevent directory traversal
	if !strings.HasPrefix(filePath, s.pcFolderPath) {
		http.Error(w, "invalid file path", http.StatusBadRequest)
		return
	}

	file, err := os.Open(filePath)
	if err != nil {
		http.Error(w, err.Error(), http.StatusNotFound)
		return
	}
	defer file.Close()

	w.Header().Set("Content-Disposition", fmt.Sprintf("attachment; filename=%s", filename))
	io.Copy(w, file)
}

func (s *Server) transferFiles(w http.ResponseWriter, r *http.Request) {
	var req TransferRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}

	// Handle different transfer modes
	switch req.Mode {
	case "pc_to_phone":
		// Files are already in PC folder, just return success
		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(map[string]string{"status": "ready_for_download"})
	case "phone_to_pc":
		// Files will be uploaded via upload endpoint
		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(map[string]string{"status": "ready_for_upload"})
	case "bidirectional":
		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(map[string]string{"status": "bidirectional_transfer_initiated"})
	default:
		http.Error(w, "invalid transfer mode", http.StatusBadRequest)
	}
}

func (s *Server) scanDevices(w http.ResponseWriter, r *http.Request) {
	// Simple device discovery - return current server info
	localIP := getLocalIP()
	devices := []ConnectionInfo{
		{
			IP:       localIP,
			Port:     strings.TrimPrefix(PORT, ":"),
			DeviceID: generateDeviceID(),
		},
	}
	json.NewEncoder(w).Encode(devices)
}

func getLocalIP() string {
	conn, err := net.Dial("udp", "8.8.8.8:80")
	if err != nil {
		return ""
	}
	defer conn.Close()

	localAddr := conn.LocalAddr().(*net.UDPAddr)
	return localAddr.IP.String()
}

func getFilesInFolder(folderPath string) ([]FileInfo, error) {
	var files []FileInfo

	err := filepath.Walk(folderPath, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}

		// Skip the root folder itself
		if path == folderPath {
			return nil
		}

		relPath, _ := filepath.Rel(folderPath, path)
		files = append(files, FileInfo{
			Name:     relPath,
			Size:     info.Size(),
			IsDir:    info.IsDir(),
			Modified: info.ModTime().Format(time.RFC3339),
		})

		// Don't recurse into subdirectories for now
		if info.IsDir() {
			return filepath.SkipDir
		}

		return nil
	})

	return files, err
}

func generateDeviceID() string {
	b := make([]byte, 8)
	rand.Read(b)
	return fmt.Sprintf("%x", b)
}


