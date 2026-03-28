extends Control

@onready var output_label = $Label
@onready var input_field = $TextEdit

var http_client = HTTPClient.new()
var is_requesting = false
var request_sent = false # [추가] 요청을 이미 보냈는지 체크하는 변수
var response_data = ""

func _ready():
	set_process(false)

func _on_send_button_pressed():
	if is_requesting: return
	
	var user_text = input_field.text.strip_edges()
	if user_text == "": return
	
	http_client.close()
	
	output_label.text = "서버 연결 중..."
	response_data = ""
	is_requesting = true
	request_sent = false # 요청 상태 초기화
	
	# 주소에서 http:// 제거 확인
	var err = http_client.connect_to_host("127.0.0.1", 8000)
	
	if err != OK:
		output_label.text = "연결 설정 에러"
		is_requesting = false
	else:
		set_process(true)

func _process(_delta):
	http_client.poll()
	var status = http_client.get_status()

	# 1. 연결 대기
	if status == HTTPClient.STATUS_CONNECTING or status == HTTPClient.STATUS_RESOLVING:
		return

	# 2. 연결 완료 및 요청 송신 (딱 한 번만 실행)
	if status == HTTPClient.STATUS_CONNECTED:
		if not request_sent:
			var prompt = input_field.text.uri_encode()
			var path = "/ask_stream?prompt=" + prompt
			var headers = ["User-Agent: Godot", "Accept: */*"]
			
			var err = http_client.request(HTTPClient.METHOD_GET, path, headers)
			if err == OK:
				request_sent = true # [핵심] 요청을 보냈음을 표시하여 중복 방지
				output_label.text = "답변을 기다리는 중..."
			else:
				output_label.text = "요청 전송 실패"
		return

	# 3. 데이터 수신 (스트리밍)
	if status == HTTPClient.STATUS_BODY:
		if http_client.has_response():
			# chunk를 계속 읽어옵니다.
			var chunk = http_client.read_response_body_chunk()
			if chunk.size() > 0:
				var text = chunk.get_string_from_utf8()
				response_data += text
				output_label.text = response_data

	# [추가] 스트리밍 데이터가 더 이상 없고, 서버가 전송을 마쳤는지 확인
			# get_response_body_length가 -1이거나 남은 바이트가 0이면 종료로 판단
			if http_client.get_status() != HTTPClient.STATUS_BODY or http_client.get_response_body_length() == 0:
				_finalize_request()

	# 3. 물리적 연결 종료 체크
	if status == HTTPClient.STATUS_DISCONNECTED or status == HTTPClient.STATUS_CANT_CONNECT:
		_finalize_request()

# 중복되는 종료 로직을 함수로 분리하여 관리합니다.
func _finalize_request():
	if is_requesting:
		is_requesting = false
		request_sent = false
		set_process(false)
		http_client.close() # 확실하게 닫아줌
		print("통신 종료 및 초기화 완료")
