import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../models/waste_report.dart';

class SocketService {
  late IO.Socket socket;
  static const String serverUrl = 'http://localhost:3000';

  void connect() {
    socket = IO.io(serverUrl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
    });

    socket.connect();

    socket.onConnect((_) {
      print('Admin connected to server');
    });

    socket.onDisconnect((_) {
      print('Admin disconnected from server');
    });
  }

  void onNewReport(Function(WasteReport) callback) {
    socket.on('new_report', (data) {
      callback(WasteReport.fromJson(data));
    });
  }

  void onReportUpdated(Function(WasteReport) callback) {
    socket.on('report_updated', (data) {
      callback(WasteReport.fromJson(data));
    });
  }

  void disconnect() {
    socket.disconnect();
  }
}