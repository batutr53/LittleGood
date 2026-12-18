extends CanvasLayer
class JoystickOverlay extends Control:
	var origin: Vector2=Vector2.ZERO
	var active: bool=false
	var movement: Vector2=Vector2.ZERO
	func _draw():
		if not active:return
		draw_circle(origin,66,Color(.05,.07,.08,.42));draw_arc(origin,66,0,TAU,48,Color(.76,.65,.42,.75),3.0)
		draw_circle(origin+Vector2(movement.x,-movement.y)*65,26,Color(.7,.6,.4,.55))
var session
var frame: PanelContainer
var title: Label
var vitals: Label
var coins: Label
var page: PanelContainer
var page_text: RichTextLabel
var chat: PanelContainer
var realm_panel: PanelContainer
var dock_panel: PanelContainer
var combat_panel: PanelContainer
var target_panel: PanelContainer
var target_label: Label
var joystick_visual: JoystickOverlay
var joystick_origin: Vector2=Vector2.ZERO
var touch_active: bool=false
var touch_move: Vector2=Vector2.ZERO
var chat_text: RichTextLabel
var message: LineEdit
var selected_page: String=""
var attribute_draft: Dictionary={}
var attribute_draft_class: String=""
var palette=Color("c4a76c")

func _ready():
	layer=20
	_build()
	set_process_unhandled_input(true)
	get_viewport().size_changed.connect(_layout)
	call_deferred("_layout")

func panel(parent: Node,rect: Rect2,alpha: float=.88)->PanelContainer:
	var n=PanelContainer.new();n.position=rect.position;n.size=rect.size;var s=StyleBoxFlat.new();s.bg_color=Color("111923",alpha);s.border_color=Color("877046");s.set_border_width_all(2);s.set_corner_radius_all(7);n.add_theme_stylebox_override("panel",s);parent.add_child(n);return n
func label(text_value: String,size: int=18,color: Color=Color("eee6d0"))->Label:
	var n=Label.new();n.text=text_value;n.add_theme_font_size_override("font_size",size);n.add_theme_color_override("font_color",color);return n
func _build():
	var root=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(root)
	joystick_visual=JoystickOverlay.new();joystick_visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);joystick_visual.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.add_child(joystick_visual)
	frame=panel(root,Rect2(16,14,365,100));var v=VBoxContainer.new();frame.add_child(v);title=label("LITTLE GOD · YABANORMAN",19,palette);vitals=label("Lv 1  ·  HP —/—  ·  MP —/—",16);coins=label("Odun 0 · Taş 0 · Altın 0",14,Color("ccd2cc"));v.add_child(title);v.add_child(vitals);v.add_child(coins)
	realm_panel=panel(root,Rect2(0,0,330,52));realm_panel.name="RealmPanel";var top_row=HBoxContainer.new();realm_panel.add_child(top_row);var realm=label("WILDTERRACE  ·  KANAL 1",15,palette);top_row.add_child(realm)
	target_panel=panel(root,Rect2(0,0,250,54),.82);target_panel.name="TargetPanel";target_label=label("Hedef aranıyor…",14,Color("e8d2a3"));target_panel.add_child(target_label)
	chat=panel(root,Rect2(16,0,360,136),.76);chat.name="ChatPanel";var cv=VBoxContainer.new();chat.add_child(cv);chat_text=RichTextLabel.new();chat_text.bbcode_enabled=true;chat_text.scroll_following=true;chat_text.custom_minimum_size=Vector2(320,84);chat_text.text="[color=#d7c9a0]WASD · hareket   |   E · topla[/color]";cv.add_child(chat_text);message=LineEdit.new();message.placeholder_text="Sohbet · Enter gönder";message.text_submitted.connect(_send_chat);cv.add_child(message)
	dock_panel=panel(root,Rect2(0,0,560,66));dock_panel.name="MainDock";var row=HBoxContainer.new();row.alignment=BoxContainer.ALIGNMENT_CENTER;dock_panel.add_child(row)
	for entry in [["♙","Kahraman","hero"],["▣","Çanta","inventory"],["✦","Beceriler","skills"],["⌖","Görev","quests"],["⌂","Üs","home"],["⌘","Bölgeler","regions"],["⋯","Daha","more"]]:
		var button=Button.new();button.text=entry[0]+"\n"+entry[1];button.custom_minimum_size=Vector2(64,55);button.add_theme_font_size_override("font_size",15);button.pressed.connect(_on_page.bind(entry[2]));row.add_child(button)
	combat_panel=panel(root,Rect2(0,0,530,86),.72);combat_panel.name="CombatDock";var ar=HBoxContainer.new();ar.alignment=BoxContainer.ALIGNMENT_END;combat_panel.add_child(ar)
	for entry in [["⚔\nAtak","attack"],["✦\n1","skill_0"],["✦\n2","skill_1"],["✦\n3","skill_2"],["◉\nKaç","dodge"],["✚\nCan","heal"],["⌑\nAl","interact"]]:
		var button=Button.new();button.text=entry[0];button.custom_minimum_size=Vector2(48,56);button.add_theme_font_size_override("font_size",11);button.tooltip_text=entry[0].replace("\n"," · ");button.pressed.connect(_combat.bind(entry[1]));ar.add_child(button)
	page=panel(root,Rect2(0,0,520,430));page.name="ActionPanel";page.visible=false;var pv=VBoxContainer.new();page.add_child(pv);var head=HBoxContainer.new();pv.add_child(head);var ptitle=label("DÜNYA MENÜSÜ",19,palette);head.add_child(ptitle);var close=Button.new();close.text="✕";close.pressed.connect(_close_page);head.add_child(close);page_text=RichTextLabel.new();page_text.bbcode_enabled=true;page_text.custom_minimum_size.y=120;page_text.size_flags_vertical=Control.SIZE_EXPAND_FILL;page_text.scroll_active=true;pv.add_child(page_text);var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;var controls=GridContainer.new();controls.columns=3;scroll.add_child(controls);pv.add_child(scroll);page.set_process_unhandled_input(true)
	call_deferred("_refresh_safe")

func _show_page_content():
	if selected_page=="" or not session:return
	var data=session.private_view
	if data.is_empty():return
	var run=data.kingdom.adventure.run;var hero=data.kingdom.adventure.hero;var stats=load("res://legacy/scripts/hero.gd").stats(data)
	page_text.text=_page_body(selected_page,data,run,hero,stats)

func refresh():
	if not is_node_ready() or not session:return
	var data=session.private_view
	if data.is_empty():return
	var world= data.kingdom;var run=world.adventure.run;var hero=world.adventure.hero;var stats=load("res://legacy/scripts/hero.gd").stats(data)
	title.text="%s  ·  %s"%[str(run.get("region","wildwood")).replace("_"," ").to_upper(),str(hero.get("name","Kahraman"))]
	var mana:int=int(data.get("rpg",{}).get("progression",{}).get(str(hero.get("class","warrior")),{}).get("mana",100))
	vitals.text="Lv %d   HP %d/%d   MP %d   ATK %d"%[int(hero.get("level",1)),int(hero.get("hp",0)),int(stats.get("health",0)),mana,int(stats.get("attack",0))]
	var stock=world.get("stock",{});coins.text="Odun %d · Taş %d · Demir %d · Altın %d"%[int(stock.get("wood",0))/1000,int(stock.get("stone",0))/1000,int(stock.get("iron",0))/1000,int(stock.get("gold",0))/1000]
	var progression=load("res://legacy/scripts/rpg_progression.gd");var active=progression.selected(data);var skill_buttons=combat_panel.get_child(0).get_children()
	for slot in range(3):
		var skill_index=int(active.get("bar",[0,1,2])[slot]);var skill_name=progression.skill_name(str(hero.get("class","warrior")),skill_index,true)
		skill_buttons[slot+1].text="✦\n%d"%(slot+1);skill_buttons[slot+1].tooltip_text="%s · beceri kullan"%skill_name
	var target: Dictionary={};var distance:=INF
	for enemy in run.get("enemies",[]):
		if int(enemy.hp)<=0:continue
		var d=Vector2(float(enemy.x)-float(run.get("x",240)),float(enemy.y)-float(run.get("y",1260))).length()
		if (session.selected_id>0 and int(enemy.id)==session.selected_id) or (session.selected_id==0 and d<distance):target=enemy;distance=d
	if target.is_empty():target_label.text="Yakında hedef yok"
	else:target_label.text="%s · %d/%d HP"%[str(target.kind).replace("_"," ").capitalize(),int(target.hp),int(load("res://legacy/scripts/adventure.gd").enemies().get(target.kind,{}).get("health",100))]
	if selected_page!="":_show_page_content()

func _page_body(which: String,data: Dictionary,run: Dictionary,hero: Dictionary,stats: Dictionary)->String:
	var w=data.kingdom;var rpg=data.get("rpg",{});var lines=""
	match which:
		"hero":
			var cls=str(hero.get("class","warrior"))
			var progression=rpg.get("progression",{}).get(cls,{"attributes":{}});var attrs=progression.get("attributes",{});var draft=attribute_draft if attribute_draft_class==cls and not attribute_draft.is_empty() else attrs;var spent:=0
			for key in draft:spent+=int(draft[key])-int(attrs.get(key,0))
			var preview_data=data.duplicate(true);preview_data.rpg.progression[cls].attributes=draft.duplicate(true);var preview=load("res://legacy/scripts/hero.gd").stats(preview_data)
			lines="[b]KAHRAMAN[/b]\n%s · %s · Seviye %d\nGüç %d   Çeviklik %d\nZekâ %d   Büyü %d   Dayanıklılık %d\nSaldırı %d · Savunma %d · Can %d\nKullanılabilir stat puanı: %d\nÖnizleme: +%d puan · Dağılımı onayla\nAktif seferde sınıf ve stat değişmez."%[hero.get("name",""),cls.capitalize(),int(hero.get("level",1)),int(draft.get("strength",0)),int(draft.get("dexterity",0)),int(draft.get("intelligence",0)),int(draft.get("magic",0)),int(draft.get("vitality",0)),int(preview.get("attack",0)),int(preview.get("defense",0)),int(preview.get("health",0)),load("res://legacy/scripts/rpg_progression.gd").points(data)-spent,spent]
		"inventory":
			var items=w.get("industry",{}).get("items",[]);var equipped=hero.get("equipment",{})
			lines="[b]ÇANTA · %d eşya[/b]\n"%items.size()
			var recipes=load("res://legacy/scripts/industry.gd").recipes()
			for item in items:
				var recipe: Dictionary=recipes.get(str(item.get("recipe","")),{});var category=str(recipe.get("category","malzeme"));var worn:=false
				for slot in equipped:
					if int(equipped[slot])==int(item.get("id",0)):worn=true
				lines+="• %s  #%d · %s%s\n"%[str(item.get("recipe","Eşya")).replace("_"," ").capitalize(),int(item.get("id",0)),category," · Kuşanılı" if worn else ""]
				if not recipe.is_empty():
					var allowed=recipe.get("classes",[])
					if not allowed.is_empty():lines+="    Sınıflar: %s\n"%", ".join(allowed)
					if recipe.has("effects"):lines+="    Etkiler: %s\n"%str(recipe.effects)
			if items.is_empty():lines+="Çanta boş. Seferlerde ganimet topla."
			lines+="\nKuşanılmış: %s"%str(equipped)
			lines+="\nGanimet: %s"%str(run.get("cargo",{}))
		"skills":
			var cls=str(hero.get("class","warrior"));var progress=rpg.get("progression",{}).get(cls,{});lines="[b]BECERİLER · %s[/b]\nBeceri puanı: %d\nUzmanlık: %s\n"%[cls.capitalize(),int(progress.get("skill_points",0)),str(progress.get("specialization",cls)).capitalize()]
			for i in range(6):lines+="%d. %s · kademe %d\n"%[i+1,load("res://legacy/scripts/rpg_progression.gd").skill_name(cls,i),int(progress.get("skills",[])[i]) if progress.get("skills",[]).size()>i else 0]
		"quests":
			var kingdom=load("res://legacy/scripts/kingdom.gd");var quest=kingdom.current(data)
			lines="[b]SEFER · %s[/b]\n%s\n\nCanlı düşman: %d\nGanimet: %s\n"%[str(run.get("region","wildwood")).replace("_"," ").capitalize(),"Sefere çıktın" if run.get("active",false) else "Üste dönük",run.get("enemies",[]).filter(func(e):return e.hp>0).size(),str(run.get("cargo",{}))]
			if quest.is_empty():lines+="Sıradaki bölge/krallık hedefi henüz açılmadı."
			else:
				lines+="[b]%s · Seviye %d[/b]\n"%[str(quest.get("name",quest.id)),int(quest.get("level",1))]
				for objective in quest.get("objectives",[]):lines+="• %s: %d / %d\n"%[str(objective.get("key",objective.kind)).replace("_"," ").capitalize(),roundi(kingdom.progress(data,objective)),int(objective.target)]
				lines+="\nÖn koşullar: %s"%(", ".join(quest.get("prerequisites",[])) if not kingdom.complete(data,quest) else "Tamamlandı — ödülü almak için Al düğmesine dokun.")
		"home":
			lines="[b]YERLEŞİM · %s[/b]\n%s\n\nBinalar %d · İşçiler %d\nKaynak: Odun %d · Taş %d · Demir %d · Altın %d\n"%[w.get("name","Yabanorman Üssü"),"Sefere dönmek için yeni bölge seç" if run.get("active",false) else "Üs hazır · gelişimi sürüyor",w.get("buildings",[]).size(),w.get("workers",[]).size(),int(w.stock.get("wood",0))/1000,int(w.stock.get("stone",0))/1000,int(w.stock.get("iron",0))/1000,int(w.stock.get("gold",0))/1000]
			var building_names=load("res://legacy/scripts/kingdom.gd").buildings()
			for building in w.get("buildings",[]):
				var ratio:=100 if int(building.required)<=0 else mini(100,int(building.progress)*100/maxi(1,int(building.required)))
				lines+="• %s %d · %s · %d%%\n"%[_localized_building_name(building_names,str(building.kind)),int(building.level),"Hazır" if ratio>=100 else "İnşaat",ratio]
			for worker in w.get("workers",[]):
				var assignment:="Boşta"
				if int(worker.get("building",0))>0:
					var found=w.buildings.filter(func(b):return int(b.id)==int(worker.building))
					assignment=_localized_building_name(building_names,str(found[0].kind)) if not found.is_empty() else "Atama bulunamadı"
				elif load("res://legacy/scripts/colony.gd").reserved(w,int(worker.id)):
					var job=w.colony.jobs[str(int(worker.id))];assignment="%s · yük %d/6"%[str(job.resource).capitalize(),int(job.buffer)/1000]
				lines+="• %s · %s\n"%[worker.get("name","İşçi"),assignment]
		"building":
			var id=session.selected_building_id;var matches=w.get("buildings",[]).filter(func(building):return int(building.id)==id)
			if matches.is_empty():lines="Seçilen bina artık mevcut değil."
			else:
				var building=matches[0];var K=load("res://legacy/scripts/kingdom.gd");var definition=K.buildings().get(str(building.kind),{});var report=load("res://legacy/scripts/estate.gd").collection_state(data,id);var ratio:=100 if int(building.required)<=0 else mini(100,int(building.progress)*100/maxi(1,int(building.required)))
				lines="[b]%s · Seviye %d[/b]\nİnşaat: %d%% · %s\nİstenen kaynak: %s\nÜretim: %s\nSeç: panelden yükselt, çalışan ata, taşı veya hazır ürünü topla."%[_localized_building_name(K.buildings(),str(building.kind)),int(building.level),ratio,"Tamamlandı" if K.ready(building) else "Sürüyor",str(K.upgrade_cost(building)),str(report.get("pending",{}))]
		"regions":
			lines="[b]DÜNYA BÖLGELERİ[/b]\n"
			for id in ["wildwood","iron_hills","ashen_desert","sanctuary"]:lines+="• %s — %s\n"%[id.replace("_"," ").capitalize(),"Açık" if load("res://legacy/scripts/regions.gd").unlocked(data,id) else "Kilitli"]
		"more":
			lines="[b]YOLCULUK[/b]\n"
			for id in ["wildwood","iron_hills","ashen_desert","sanctuary"]:lines+="%s: %s\n"%[id.replace("_"," ").capitalize(),"Bölgeye git" if load("res://legacy/scripts/regions.gd").unlocked(data,id) else "Kilitli"]
			lines+="\nKanal: 1 · Çevrimiçi\nAyarlar · Ses · Erişilebilirlik"
	return lines

func _on_page(which: String):
	if which in ["attack","skill","dodge","heal","interact"]:_combat(which);return
	if which=="more":selected_page="more"
	elif which=="home":
		if session.private_view.kingdom.adventure.run.get("active",false):session.action("home")
		selected_page="home"
	else:selected_page=which
	page.visible=true;session.panel_open=true;_make_page_controls();_show_page_content()

func show_building(id: int):
	session.selected_building_id=id;selected_page="building";page.visible=true;session.panel_open=true;_make_page_controls();_show_page_content()

func _make_page_controls():
	var grid=page.get_child(0).get_child(2).get_child(0)
	for child in grid.get_children():child.queue_free()
	var buttons=[]
	match selected_page:
		"regions","more":
			for id in ["wildwood","iron_hills","ashen_desert","sanctuary"]:
				if load("res://legacy/scripts/regions.gd").unlocked(session.private_view,id):buttons.append([id.replace("_"," ").capitalize(),"region",{"region":id}])
		"home":
			buttons.append(["İşçi al","recruit",{}]);buttons.append(["Kerestehane kur","build",{"kind":"lumber","cell":35}]);buttons.append(["Çiftlik kur","build",{"kind":"farm","cell":36}]);buttons.append(["Taş ocağı kur","build",{"kind":"quarry","cell":37}]);buttons.append(["Demir madeni kur","build",{"kind":"mine","cell":38}])
			var kingdom=load("res://legacy/scripts/kingdom.gd");var workers=session.private_view.kingdom.get("workers",[]);var buildings=session.private_view.kingdom.get("buildings",[])
			for worker in workers:
				if load("res://legacy/scripts/colony.gd").reserved(session.private_view,int(worker.id)):
					var job=session.private_view.colony.jobs[str(int(worker.id))]
					if int(job.buffer)>0:buttons.append(["Topla · %s (%s %d)"%[str(worker.name),str(job.resource),int(job.buffer)/1000],"gather_collect",{"worker":int(worker.id)}])
					else:buttons.append(["İşi durdur · "+str(worker.name),"gather_release",{"worker":int(worker.id)}])
					continue
				if int(worker.get("building",0))>0:buttons.append(["Boşta bırak · "+str(worker.get("name","İşçi")),"worker",{"worker":int(worker.id),"building":0}]);continue
				for resource in ["wood","stone","gold","copper","silver","clay","water"]:
					if int(load("res://legacy/scripts/colony.gd").source(session.private_view,resource))<0:continue
					buttons.append(["%s → %s"%[str(worker.name),{"wood":"Odun","stone":"Taş","gold":"Altın","copper":"Bakır","silver":"Gümüş","clay":"Kil","water":"Su"}[resource]],"gather_job",{"worker":int(worker.id),"resource":resource}])
				for building in buildings:
					if not kingdom.ready(building) or kingdom.assignment_reason(session.private_view,int(worker.id),int(building.id))!="":continue
					buttons.append([str(worker.get("name","İşçi"))+" → "+_localized_building_name(kingdom.buildings(),str(building.kind)),"worker",{"worker":int(worker.id),"building":int(building.id)}]);break
		"building":
			var w=session.private_view;var K=load("res://legacy/scripts/kingdom.gd");var id=session.selected_building_id;var entries=w.kingdom.buildings.filter(func(building):return int(building.id)==id)
			if not entries.is_empty():
				var building=entries[0];buttons.append(["Yükselt","upgrade",{"id":id}]);buttons.append(["Taşı · yeni yere dokun","move_building_mode",{"id":id}])
				var estate=load("res://legacy/scripts/estate.gd");var report=estate.collection_state(w,id)
				if report.code=="ready":buttons.append(["Ürünü topla","collect",{"id":id}])
				for worker in w.kingdom.workers:
					if int(worker.building)==id:buttons.append(["İşçiyi boşalt · "+str(worker.name),"worker",{"worker":int(worker.id),"building":0}])
					elif int(worker.building)==0 and K.assignment_reason(w,int(worker.id),id)=="":buttons.append(["İşçi ata · "+str(worker.name),"worker",{"worker":int(worker.id),"building":id}])
		"skills":
			for i in range(6):buttons.append(["Beceri %d geliştir"%(i+1),"train",{"index":i}])
		"quests":
			var kingdom=load("res://legacy/scripts/kingdom.gd");var quest=kingdom.current(session.private_view)
			if not quest.is_empty() and kingdom.complete(session.private_view,quest):buttons.append(["Görevi tamamla · ödülü al","claim",{"quest":str(quest.id)}])
		"hero":
			for cls in ["warrior","priest","mage","rogue"]:buttons.append([cls.capitalize(),"class",{"class":cls}])
			var active_class=str(session.private_view.rpg.active);var attrs=session.private_view.rpg.progression[active_class].attributes
			if attribute_draft_class!=active_class or attribute_draft.is_empty():attribute_draft=attrs.duplicate(true);attribute_draft_class=active_class
			for key in ["strength","dexterity","intelligence","magic","vitality"]:buttons.append(["+ "+key.capitalize(),"draft",{"attribute":key}])
			buttons.append(["Statları onayla","allocate",{}])
		"inventory":
			var world=session.private_view;var hero=world.kingdom.adventure.hero;var equipped=hero.get("equipment",{});var industry=load("res://legacy/scripts/industry.gd")
			for item in world.kingdom.get("industry",{}).get("items",[]):
				var recipe=industry.recipes().get(item.recipe,{});var slot=str(recipe.get("category",""))
				if not slot in ["weapon","shield","armor","artifact"]:continue
				var allowed=recipe.get("classes",["warrior"] if slot!="artifact" else ["warrior","priest","mage","rogue"])
				if not str(hero.get("class","warrior")) in allowed:continue
				var is_worn=int(equipped.get(slot,0))==int(item.id)
				buttons.append([("Çıkar · " if is_worn else "Kuşan · ")+str(item.recipe).replace("_"," "),"equip",{"slot":slot,"id":0 if is_worn else int(item.id)}])
				if buttons.size()>=15:break
	for item in buttons:
		var b=Button.new();b.text=item[0];b.custom_minimum_size=Vector2(145,42)
		if item[1]=="draft":b.pressed.connect(_draft_stat.bind(str(item[2].attribute)))
		elif item[1]=="allocate":b.pressed.connect(_confirm_stats)
		elif item[1]=="move_building_mode":b.pressed.connect(_begin_move_building.bind(int(item[2].id)))
		else:b.pressed.connect(_action.bind(item[1],item[2]))
		grid.add_child(b)
	if selected_page=="home":
		var kingdom=load("res://legacy/scripts/kingdom.gd")
		for building in session.private_view.kingdom.get("buildings",[]):
			if kingdom.ready(building):var b=Button.new();b.text="Topla: "+_localized_building_name(kingdom.buildings(),str(building.kind));b.pressed.connect(_action.bind("collect",{"id":int(building.get("id",0))}));grid.add_child(b)

func _localized_building_name(data: Dictionary,kind: String)->String:
	var raw=data.get(kind,{}).get("name",kind)
	return str(raw[1]) if raw is Array and raw.size()>1 else str(raw)

func _draft_stat(key: String):
	if attribute_draft.is_empty():return
	var data=session.private_view;var progression=load("res://legacy/scripts/rpg_progression.gd");var used:=0
	var attrs=progression.selected(data).get("attributes",{})
	for name in attribute_draft:used+=int(attribute_draft[name])-int(attrs.get(name,0))
	if used<progression.points(data) and int(attribute_draft.get(key,0))<70:attribute_draft[key]=int(attribute_draft.get(key,0))+1
	_show_page_content();_make_page_controls()

func _confirm_stats():
	if attribute_draft.is_empty():return
	session.action("allocate",attribute_draft.duplicate(true));attribute_draft.clear();_show_page_content();_make_page_controls()

func _begin_move_building(id: int):
	session.move_building_id=id;page_text.text="Yeni yer için uygun boş araziye dokun.";page.visible=false;session.panel_open=false

func _action(key: String,args: Dictionary):session.action(key,args);_show_page_content()
func _combat(kind: String):
	var skill_slot:=0
	if kind.begins_with("skill_"):skill_slot=clampi(int(kind.trim_prefix("skill_")),0,2);kind="skill"
	var player=session.level.players_container.get_node_or_null(str(multiplayer.get_unique_id()))
	if kind=="attack":session.pending.attack=true
	elif kind=="skill":session.pending.skill=true;session.pending.skill_slot=skill_slot
	elif kind=="dodge":session.pending.dodge=true
	elif kind=="heal":session.pending.heal=true
	elif kind=="interact":session.pending.interact=true
	if player and kind in ["attack","skill"]:
		var avatar=session.view.actors.get(multiplayer.get_unique_id());if avatar:avatar.cue("Attack" if kind=="attack" else "Cast")
func _close_page():page.visible=false;selected_page="";session.panel_open=false
func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE and page.visible:_close_page();get_viewport().set_input_as_handled()
func _unhandled_input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE and page.visible:_close_page();get_viewport().set_input_as_handled()
		elif event.keycode==KEY_I:_on_page("inventory")
		elif event.keycode==KEY_K:_on_page("skills")
		elif event.keycode==KEY_J:_on_page("quests")
		elif event.keycode==KEY_H:_on_page("home")
		elif event.keycode==KEY_M:_on_page("regions")
func _send_chat(text_value: String):
	if text_value.strip_edges().is_empty():return
	var player=session.level.players_container.get_node_or_null(str(multiplayer.get_unique_id()))
	if player:session.level._on_chat_message_sent(text_value)
	message.clear();message.release_focus()
func add_message(nick: String,text_value: String):chat_text.append_text("\n[color=#cbb784]%s:[/color] %s"%[nick,text_value])
func _refresh_safe():
	if not is_node_ready():return
	_layout()

func _layout():
	if not is_node_ready():return
	var bounds=get_viewport().get_visible_rect().size;var safe=DisplayServer.get_display_safe_area();var margin=Vector2(16,14)
	if safe.size.x>0 and safe.size.y>0:margin=Vector2(maxf(16,safe.position.x),maxf(14,safe.position.y))
	frame.position=margin;frame.size=Vector2(minf(380,bounds.x*.48),100)
	realm_panel.position=Vector2(maxf(frame.size.x+margin.x+8,bounds.x-346),14)
	chat.position=Vector2(16,bounds.y-276);chat.size=Vector2(minf(360,bounds.x*.35),136)
	var dock_width=minf(470,bounds.x*.48);dock_panel.position=Vector2((bounds.x-dock_width)*.5,bounds.y-78);dock_panel.size=Vector2(dock_width,66)
	var item_width=(dock_width-16)/7.0
	for button in dock_panel.get_child(0).get_children():button.custom_minimum_size.x=item_width;button.add_theme_font_size_override("font_size",12 if item_width<62 else 14)
	combat_panel.position=Vector2(maxf(8,bounds.x-368),bounds.y-166);combat_panel.size=Vector2(minf(360,bounds.x-16),76)
	page.position=Vector2((bounds.x-520)*.5,(bounds.y-430)*.5)
	target_panel.position=Vector2(maxf(390,bounds.x-270),76)
	var joy_width:float=390.0
	if OS.has_feature("mobile"):
		combat_panel.position=Vector2(maxf(8,bounds.x-368),bounds.y-166);combat_panel.size=Vector2(minf(360,bounds.x-16),76);chat.position.y=bounds.y-285

func _input(event):
	if not OS.has_feature("mobile"):return
	var bounds=get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x<bounds.x*.38 and event.position.y>bounds.y-145:
			touch_active=true;joystick_origin=event.position;touch_move=Vector2.ZERO;get_viewport().set_input_as_handled()
		elif not event.pressed and touch_active:
			touch_active=false;touch_move=Vector2.ZERO;get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and touch_active:
		touch_move=Vector2(event.position.x-joystick_origin.x,-(event.position.y-joystick_origin.y)).limit_length(65)/65.0
		get_viewport().set_input_as_handled()
	joystick_visual.origin=joystick_origin;joystick_visual.movement=touch_move;joystick_visual.active=OS.has_feature("mobile") and touch_active;joystick_visual.queue_redraw()


