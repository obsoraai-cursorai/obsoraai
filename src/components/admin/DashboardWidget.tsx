import React from 'react';
import { View, Text, StyleSheet, TouchableOpacity } from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';

interface DashboardWidgetProps {
  title: string;
  children: React.ReactNode;
  onPress?: () => void;
  showMenu?: boolean;
  onMenuPress?: () => void;
  height?: number;
  width?: number;
  backgroundColor?: string;
  borderColor?: string;
}

const DashboardWidget: React.FC<DashboardWidgetProps> = ({
  title,
  children,
  onPress,
  showMenu = true,
  onMenuPress,
  height,
  width,
  backgroundColor = '#1E293B',
  borderColor = '#374151',
}) => {
  const Container = onPress ? TouchableOpacity : View;

  return (
    <Container
      style={[
        styles.container,
        {
          height,
          width,
          backgroundColor,
          borderColor,
        },
      ]}
      onPress={onPress}
      activeOpacity={onPress ? 0.8 : 1}
    >
      <View style={styles.header}>
        <Text style={styles.title}>{title}</Text>
        {showMenu && (
          <TouchableOpacity onPress={onMenuPress} style={styles.menuButton}>
            <MaterialIcons name="more-vert" size={20} color="#6B7280" />
          </TouchableOpacity>
        )}
      </View>
      
      <View style={styles.content}>
        {children}
      </View>
    </Container>
  );
};

const styles = StyleSheet.create({
  container: {
    backgroundColor: '#1E293B',
    borderRadius: 12,
    padding: 16,
    borderWidth: 1,
    borderColor: '#374151',
  },
  header: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 16,
  },
  title: {
    fontSize: 16,
    fontWeight: 'bold',
    color: '#F8FAFC',
  },
  menuButton: {
    padding: 4,
  },
  content: {
    flex: 1,
  },
});

export default DashboardWidget;
